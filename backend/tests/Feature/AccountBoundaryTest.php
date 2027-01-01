<?php

namespace Tests\Feature;

use App\Models\Book;
use App\Models\User;
use Database\Seeders\ShowcaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AccountBoundaryTest extends TestCase
{
    use RefreshDatabase;

    private function account(string $role='borrower'): User
    {
        return User::create(['name'=>'Test','phone'=>'+12025550132','role'=>$role,
            'phone_verified_at'=>now(),'password'=>'Private-Example-1']);
    }

    public function test_owner_can_create_edit_and_find_only_permitted_inventory(): void
    {
        $this->seed(ShowcaseSeeder::class);
        $owner=$this->account('owner');
        Sanctum::actingAs($owner);
        $c=$this->postJson('/api/categories',['name'=>'Travel','name_en'=>'Travel','name_ar'=>'رحلات'])
            ->assertCreated()->json('category.id');
        $book=['title'=>'الرحلة الأولى','author'=>'كاتب','price'=>120,'quantity'=>2,
            'category_id'=>$c,'description'=>'وصف الكتاب','isbn'=>'9780306406157'];
        $id=$this->postJson('/api/books',$book)->assertCreated()->json('book.id');
        $this->getJson('/api/books/'.$id)->assertOk()->assertJsonPath('book.description','وصف الكتاب');
        foreach (['Travel','رحلات','الرحله الاولي','كاتب','9780306406157'] as $term)
            $this->getJson('/api/books?search='.urlencode($term))->assertOk()->assertJsonFragment(['title'=>$book['title']]);
        $this->putJson('/api/books/'.$id,['quantity'=>0])->assertOk();
        $this->getJson('/api/books?isbn=9780306406157')->assertJsonCount(0,'books');
        $this->getJson('/api/books?availability=out&isbn=9780306406157')->assertJsonCount(1,'books');
        $this->getJson('/api/inventory')->assertJsonCount(1,'books');
        Sanctum::actingAs(User::wherePhone('showcase-library')->first());
        $this->putJson('/api/books/'.$id,['quantity'=>6])->assertForbidden();
        $this->deleteJson('/api/books/'.$id)->assertForbidden();
        $this->postJson('/api/books',$book)->assertForbidden();
        $this->deleteJson('/api/categories/'.$c)->assertForbidden();
    }

    public function test_two_factor_challenge_needs_password_and_expires(): void
    {
        Http::preventStrayRequests();
        config(['services.lending_sms.driver'=>'custom','services.lending_sms.key'=>'test-only',
            'services.lending_sms.url'=>'https://example.test/otp']);
        $user=$this->account();
        $user->forceFill(['two_factor'=>true])->save();
        Http::fake(function ($request) use (&$code) {
            preg_match('/[0-9]{5}/',$request['message'],$m);
            $code=$m[0];
            return Http::response(['success'=>true]);
        });
        $input=['phone'=>$user->phone];
        $this->postJson('/api/auth/request-otp',$input)->assertUnprocessable();
        $this->postJson('/api/auth/sign-in',$input+['password'=>'incorrect'])->assertUnprocessable();
        Http::assertNothingSent();
        $this->postJson('/api/auth/sign-in',$input+['password'=>'Private-Example-1'])->assertOk()->assertJsonMissingPath('token');
        $this->travel(11)->minutes();
        $this->postJson('/api/auth/verify-otp',$input+['code'=>$code])->assertUnprocessable();
        $this->assertSame(0,$user->tokens()->count());
        $this->postJson('/api/auth/sign-in',$input+['password'=>'Private-Example-1'])->assertOk();
        $this->postJson('/api/auth/verify-otp',$input+['code'=>$code])->assertOk()->assertJsonStructure(['token']);
    }

    public function test_delete_requires_identity_and_blocks_unsettled_orders(): void
    {
        $this->seed(ShowcaseSeeder::class);
        $user=$this->account();
        Sanctum::actingAs($user);
        $body=['current_password'=>'Private-Example-1','action'=>'delete'];
        $this->deleteJson('/api/profile',['action'=>'delete','current_password'=>'incorrect'])->assertUnprocessable();
        $this->postJson('/api/orders',['payment_info'=>'cash','delivery_address'=>'Test','items'=>[
            ['book_id'=>Book::latest('id')->value('id'),'return_date'=>today()->addWeek()->toDateString()]]])->assertCreated();
        $this->deleteJson('/api/profile',$body)->assertConflict();
        $this->assertNull($user->fresh()->disabled_at);
    }

    public function test_expired_reservations_and_due_notices_are_deduplicated_and_private(): void
    {
        $this->seed(ShowcaseSeeder::class);
        $reader=User::whereRole('borrower')->first();
        $order=$reader->orders()->whereStatus('received')->firstOrFail();
        $order->items()->update(['return_date'=>today()->addDay()->toDateString()]);
        Sanctum::actingAs($reader);
        $this->getJson('/api/notices')->assertOk()->assertJsonPath('unread',1);
        $this->getJson('/api/notices')->assertOk()->assertJsonPath('unread',1);
        $this->travel(2)->days();
        $this->getJson('/api/notices')->assertJsonPath('notices.0.event','late');
        $id=DB::table('notices')->where('user_id',$reader->id)->value('id');
        Sanctum::actingAs($this->account());
        $this->patchJson('/api/notices',['id'=>$id])->assertNotFound();
    }

    public function test_google_account_links_to_verified_address_without_new_registration(): void
    {
        $user=$this->account();
        $user->forceFill(['email'=>'reader@example.test','email_verified_at'=>now()])->save();
        config(['services.google.id'=>'client','services.google.secret'=>'example',
            'services.google.redirect'=>'http://localhost/api/google/callback']);
        Http::preventStrayRequests();
        Http::fake([
            'https://oauth2.googleapis.com/token'=>Http::response(['access_token'=>'test-local']),
            'https://openidconnect.googleapis.com/v1/userinfo'=>Http::response([
                'email_verified'=>true,'email'=>$user->email,'sub'=>'demo-subject','hd'=>'example.test']),
        ]);
        $start=$this->get('/api/google/start')->assertRedirect();
        parse_str(parse_url($start->headers->get('Location'),PHP_URL_QUERY),$args);
        $url='/api/google/callback?code=example&state='.$args['state'];
        $this->get($url)->assertForbidden();
        $this->withUnencryptedCookie('waraq_flow',$args['state'])->get($url)->assertRedirect('/');
        $this->assertSame('demo-subject',$user->fresh()->google_id);
        $this->get($url)->assertForbidden();
        $this->assertSame(1,User::count());
    }
}

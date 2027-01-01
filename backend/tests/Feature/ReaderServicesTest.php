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

class ReaderServicesTest extends TestCase
{
    use RefreshDatabase;

    private function account(string $phone='+963910000023'): User
    {
        return User::create(['name'=>'Test','phone'=>$phone,'role'=>'borrower','password'=>'Before-456','phone_verified_at'=>now()]);
    }

    public function test_password_recovery_is_scoped_single_use_and_revokes_sessions(): void
    {
        $u=$this->account();
        $phone='0910000023';
        $input=compact('phone');
        $this->postJson('/api/auth/sign-in',$input+['password'=>'wrong'])->assertUnprocessable();
        $this->postJson('/api/auth/sign-in',$input+['password'=>'Before-456'])->assertOk()->assertJsonStructure(['token']);
        config(['services.lending_sms.url'=>'https://example.test/otp','services.lending_sms.key'=>'test-only']);
        Http::fake(function ($request) use (&$code) {
            preg_match('/[0-9]{5}/',$request['message'],$m);
            $code=$m[0];
            return Http::response(['success'=>true]);
        });
        $this->postJson('/api/auth/request-otp',$input+['purpose'=>'reset'])->assertOk();
        $this->postJson('/api/auth/verify-otp',compact('phone','code'))->assertUnprocessable();
        $body=compact('phone','code')+['purpose'=>'reset','password'=>'After-456','password_confirmation'=>'After-456'];
        $this->postJson('/api/auth/verify-otp',$body)->assertOk();
        $this->postJson('/api/auth/verify-otp',$body)->assertUnprocessable();
        $this->assertEquals(1,$u->tokens()->count());
        $this->postJson('/api/auth/sign-in',$input+['password'=>'Before-456'])->assertUnprocessable();
        $this->postJson('/api/auth/sign-in',['phone'=>'963910000023','password'=>'After-456'])->assertOk();
        $this->postJson('/api/auth/request-otp',['phone'=>'+96312345678'])->assertUnprocessable();
        $this->assertEquals(1,User::count());
    }

    public function test_private_profile_notes_and_scoped_support(): void
    {
        $this->seed(ShowcaseSeeder::class);
        $book=Book::first();
        $u=$this->account();
        Sanctum::actingAs($u);
        $this->patchJson('/api/profile',['name'=>'Amal','address'=>'Damascus','preferences'=>['goal'=>16,'lang'=>'en']])->assertOk();
        $this->assertSame(16,$u->fresh()->preferences['goal']);
        $this->putJson('/api/reading/'.$book->id,['shelf'=>'My list','progress'=>100,'review'=>'Shared','note'=>'Private','shared'=>true])->assertOk();
        $this->postJson('/api/messages',['owner_id'=>$book->owner_id,'book_id'=>$book->id,'type'=>'report','body'=>'Incorrect title'])->assertOk();
        Sanctum::actingAs($this->account('+963910000024'));
        $this->getJson('/api/reading')->assertJsonCount(0,'entries')->assertJsonPath('reviews.0.review','Shared')->assertJsonMissingPath('reviews.0.note');
        $this->getJson('/api/messages')->assertJsonCount(0,'messages');
        $this->patchJson('/api/messages/1',['reply'=>'x'])->assertForbidden();
        Sanctum::actingAs(User::whereRole('owner')->first());
        $this->patchJson('/api/messages/1',['reply'=>'Updated'])->assertOk();
        Sanctum::actingAs($u);
        $this->getJson('/api/notices')->assertJsonPath('unread',1);
        $this->patchJson('/api/notices')->assertOk();
        $this->getJson('/api/notices')->assertJsonPath('unread',0);
    }

    public function test_last_copy_waitlist_checkout_and_expiration(): void
    {
        $this->seed(ShowcaseSeeder::class);
        $book=Book::latest('id')->first();
        $book->update(['quantity'=>1]);
        $first=$this->account();
        $second=$this->account('+963910000024');
        $path='/api/holds/'.$book->id;
        Sanctum::actingAs($first);
        $hold=$this->putJson($path,['kind'=>'reserved'])->assertOk()->json('hold.id');
        Sanctum::actingAs($second);
        $this->putJson($path,['kind'=>'reserved'])->assertConflict();
        $this->postJson('/api/orders',['payment_info'=>'cash','delivery_address'=>'Damascus','items'=>[
            ['book_id'=>$book->id,'return_date'=>today()->addWeek()->toDateString()]]])->assertUnprocessable();
        $this->putJson($path,['kind'=>'waiting'])->assertOk();
        $this->deleteJson('/api/holds/'.$hold)->assertForbidden();
        Sanctum::actingAs($first);
        $this->deleteJson('/api/holds/'.$hold)->assertOk();
        $this->assertDatabaseHas('holds',['user_id'=>$second->id,'kind'=>'reserved']);
        $this->travel(25)->hours();
        $this->getJson('/api/books')->assertOk();
        $this->assertEquals(0,DB::table('holds')->count());
        $this->assertEquals(1,$book->fresh()->quantity);
    }
}

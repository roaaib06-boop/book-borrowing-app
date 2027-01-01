<?php

namespace Tests\Feature;

use App\Models\Book;
use App\Models\Order;
use App\Models\User;
use Database\Seeders\ShowcaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class IdentityAndInventoryTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Http::preventStrayRequests();
        $this->seed(ShowcaseSeeder::class);
    }

    public function test_inventory_changes_belong_to_the_creator(): void
    {
        $owner = User::whereRole('owner')->firstOrFail();
        $payload = ['title'=>'لغة الطيور', 'author'=>'مؤلف', 'description'=>'كتاب عن الطيور',
            'quantity'=>3, 'price'=>'17.50', 'category_id'=>$owner->books()->firstOrFail()->category_id];
        Sanctum::actingAs(User::whereRole('borrower')->firstOrFail());
        $this->postJson('/api/books', $payload)->assertForbidden();
        Sanctum::actingAs($owner);
        $id = $this->postJson('/api/books', $payload)->assertCreated()
            ->assertJsonPath('book.owner_id', $owner->id)->json('book.id');
        $url = "/api/books/$id";
        $this->getJson($url)->assertOk()->assertJsonPath('book.description', $payload['description']);
        Sanctum::actingAs(User::create(['name'=>'Other library', 'role'=>'owner',
            'phone'=>'other-library', 'password'=>'test-only-password']));
        $this->putJson($url, ['quantity'=>0])->assertForbidden();
        $this->deleteJson($url)->assertForbidden();
        $this->assertEquals(3, Book::findOrFail($id)->quantity);
        Sanctum::actingAs($owner);
        $this->putJson($url, ['quantity'=>4])->assertOk();
        $this->assertEquals(4, Book::findOrFail($id)->quantity);
        $this->deleteJson($url)->assertOk();
        $this->assertDatabaseMissing('books', ['id'=>$id]);
    }

    public function test_active_loans_block_account_deletion_and_suspension(): void
    {
        $user = User::findOrFail(Order::firstOrFail()->borrower_id);
        $user->forceFill(['password'=>'local-test-only', 'needs_password'=>false])->save();
        Sanctum::actingAs($user);
        foreach (['delete', 'disable'] as $action) {
            $this->deleteJson('/api/profile', ['current_password'=>'local-test-only', 'action'=>$action])
                ->assertStatus(409);
            $this->assertNull($user->fresh()->disabled_at);
        }
    }

    public function test_two_factor_password_does_not_issue_a_session_and_expired_code_is_rejected(): void
    {
        config(['services.lending_sms.driver'=>'custom', 'services.lending_sms.country_code'=>'963',
            'services.lending_sms.key'=>'fake-test', 'services.lending_sms.url'=>'https://sms.example.test/send']);
        $code = null;
        Http::fake(function ($request) use (&$code) {
            preg_match('/\d{5}/', $request['message'], $matches);
            $code = $matches[0];
            return Http::response(['success'=>true], 202);
        });
        $user = User::whereRole('borrower')->firstOrFail();
        $user->forceFill(['password'=>'test-password', 'phone'=>'+12025550144',
            'needs_password'=>false, 'two_factor'=>true, 'phone_verified_at'=>now()])->save();
        $phone = $user->phone;
        $this->postJson('/api/auth/request-otp', compact('phone'))->assertUnprocessable();
        Http::assertNothingSent();
        $this->postJson('/api/auth/sign-in', ['phone'=>$phone, 'password'=>'test-password'])
            ->assertOk()->assertJsonMissingPath('token');
        $this->assertNotNull($code);
        $this->travel(11)->minutes();
        $this->postJson('/api/auth/verify-otp', compact('phone', 'code'))->assertUnprocessable();
        $this->assertSame(0, $user->tokens()->count());
    }

    public function test_google_links_the_existing_verified_account_and_consumes_state_once(): void
    {
        config(['services.google.id'=>'test-only', 'services.google.secret'=>'fake-test',
            'services.google.redirect'=>'http://localhost/api/google/callback']);
        $user = User::whereRole('borrower')->firstOrFail();
        $user->forceFill(['email'=>'reader@example.test', 'email_verified_at'=>now()])->save();
        $count = User::count();
        Http::fake([
            'https://oauth2.googleapis.com/token'=>Http::response(['access_token'=>'mock-response']),
            'https://openidconnect.googleapis.com/v1/userinfo'=>Http::response([
                'email_verified'=>true, 'email'=>$user->email, 'hd'=>'example.test', 'sub'=>'fixture-identity']),
        ]);
        $start = $this->get('/api/google/start')->assertRedirect();
        parse_str(parse_url($start->headers->get('Location'), PHP_URL_QUERY), $params);
        $this->assertSame('S256', $params['code_challenge_method']);
        $url = '/api/google/callback?code=example&state='.$params['state'];
        $this->withUnencryptedCookie('waraq_flow', $params['state'])->get($url)->assertRedirect('/');
        $this->assertSame('fixture-identity', $user->fresh()->google_id);
        $this->assertSame($count, User::count());
        $this->get($url)->assertForbidden();
        Http::assertSentCount(2);
    }

    public function test_refresh_does_not_repeat_overdue_reminders(): void
    {
        $order = Order::firstOrFail();
        $order->update(['status'=>'received']);
        $item = $order->items()->firstOrFail();
        $item->forceFill(['return_date'=>today()->subDay()->toDateString(), 'returned_at'=>null])->save();
        Sanctum::actingAs(User::findOrFail($order->borrower_id));
        $this->getJson('/api/notices')->assertOk()->assertJsonFragment(['event'=>'late']);
        $this->getJson('/api/notices')->assertOk();
        $this->assertSame(1, DB::table('notices')->where('user_id', $order->borrower_id)
            ->where('event', 'late')->where('dedup', 'like', "%:late:$item->id:%")->count());
        $this->patchJson('/api/notices')->assertOk();
        $this->getJson('/api/notices')->assertJsonPath('unread', 0);
    }
}

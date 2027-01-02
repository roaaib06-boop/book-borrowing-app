<?php

namespace Tests\Feature;

use App\Models\Book;
use App\Models\Category;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class LendingFlowTest extends TestCase
{
    use RefreshDatabase;

    private function account(string $phone, string $role = 'borrower'): User
    {
        return User::create(['name' => 'Reader', 'role' => $role, 'phone' => $phone, 'password' => 'Before-123']);
    }

    protected function setUp(): void
    {
        parent::setUp();
        Http::preventStrayRequests();
        config(['services.lending_sms.driver' => 'custom']);
        config(['services.lending_sms.url' => 'https://sms.example.test/send',
            'services.lending_sms.key' => 'unit-test', 'services.lending_sms.country_code' => '963']);
    }

    public function test_new_and_existing_numbers_receive_distinct_challenges_and_replay_fails(): void
    {
        $owner = $this->account('0910000001', 'owner');
        $codes = [];
        Http::fake(function (Request $request) use (&$codes) {
            $this->assertTrue($request->hasHeader('Authorization', 'unit-test'));
            preg_match('/\d{5}/', $request['message'], $matches);
            $codes[$request['to']] = $matches[0];
            return Http::response(['success' => true], 202);
        });
        $this->postJson('/api/auth/register', ['phone' => '٠٩١٠ ٠٠٠ ٠٠٢','name'=>'Reader','email'=>'reader@example.test',
            'password'=>'Before-123','password_confirmation'=>'Before-123'])->assertCreated()->assertJsonMissingPath('code');
        $this->assertDatabaseCount('users', 1);
        $phone = '+963910000002';
        $code = $codes[$phone];
        $this->assertDatabaseMissing('otps', ['otp' => $code]);
        $this->postJson('/api/auth/request-otp', compact('phone'))->assertStatus(429);
        $this->postJson('/api/auth/verify-otp', ['phone' => $phone, 'code' => '00000'])->assertUnprocessable();
        $reader = $this->postJson('/api/auth/verify-otp', compact('phone', 'code'))->assertOk()
            ->assertJsonPath('user.role', 'borrower')->assertJsonPath('user.needs_password', false)
            ->assertJsonMissingPath('user.password');
        $this->postJson('/api/auth/verify-otp', compact('phone', 'code'))->assertUnprocessable();
        $this->postJson('/api/auth/request-otp', ['phone' => $owner->phone])->assertOk();
        $this->postJson('/api/auth/verify-otp', ['phone' => '+963910000001', 'code' => $codes['+963910000001']])
            ->assertOk()->assertJsonPath('user.role', 'owner');
        $this->withToken($reader->json('token'))->patchJson('/api/auth/password', [
            'current_password'=>'Before-123','password' => 'New-pass-867', 'password_confirmation' => 'New-pass-867',
        ])->assertOk();
        $this->assertFalse(User::wherePhone($phone)->first()->needs_password);
        Http::assertSentCount(2);
    }

    public function test_registration_and_resend_are_verified_only_once(): void
    {
        $codes = [];
        Http::fake(function (Request $req) use (&$codes) {
            preg_match('/\d{5}/', $req['message'], $matches);
            $codes[] = $matches[0];
            return Http::response([], 200);
        });
        $input = ['phone' => '+12025550131', 'name' => 'A','email'=>'book@example.test','password_confirmation'=>'Registered456', 'password' => 'Registered456'];
        $this->postJson('/api/auth/register', $input + ['role' => 'owner'])->assertUnprocessable();
        $this->postJson('/api/auth/register', $input)->assertCreated();
        $this->travel(61)->seconds();
        $this->postJson('/api/auth/register', $input)->assertCreated();
        $this->assertDatabaseCount('otps', 1);
        $this->postJson('/api/auth/verify-otp', ['phone' => $input['phone'], 'code' => $codes[1]])
            ->assertOk()->assertJsonPath('user.needs_password', false);
        $this->assertTrue(Hash::check($input['password'], User::first()->password));
        $this->travel(61)->seconds();
        $this->postJson('/api/auth/request-otp', ['phone' => $input['phone']])->assertOk();
        $this->travel(11)->minutes();
        $this->postJson('/api/auth/verify-otp', ['phone' => $input['phone'], 'code' => $codes[2]])->assertUnprocessable();
    }

    public function test_android_gateway_sends_to_the_entered_international_number(): void
    {
        config(['services.lending_sms.driver' => 'smsgate', 'services.lending_sms.username' => 'test',
            'services.lending_sms.password' => 'test']);
        Http::fake(['api.sms-gate.app/*' => Http::response(['state' => 'Pending'], 202)]);
        $this->postJson('/api/auth/request-otp', ['phone' => '+12025550144'])->assertOk();
        Http::assertSent(fn (Request $r) => $r->url() === 'https://api.sms-gate.app/3rdparty/v1/messages'
            && $r['phoneNumbers'] === ['+12025550144']
            && preg_match('/\d{5}/', $r['textMessage']['text']));
    }

    public function test_gateway_failure_creates_no_account_or_valid_code(): void
    {
        Http::fake(['*' => Http::response(['success' => false], 200)]);
        $this->postJson('/api/auth/request-otp', ['phone' => 'not-a-number'])->assertUnprocessable();
        $this->postJson('/api/auth/request-otp', ['phone' => '+12025550123'])->assertStatus(502);
        $this->assertDatabaseCount('users', 0);
        $this->assertDatabaseCount('otps', 0);
        Http::assertSentCount(1);
    }

    public function test_password_is_checked_and_other_sessions_revoked(): void
    {
        $reader = $this->account('12345678');
        $reader->createToken('old');
        $this->withToken($reader->createToken('current')->plainTextToken);
        $data = ['password' => 'New-pass-445', 'password_confirmation' => 'New-pass-445'];
        $this->patchJson('/api/auth/password', $data + ['current_password' => 'wrong'])->assertUnprocessable();
        $this->patchJson('/api/auth/password', $data + ['current_password' => 'Before-123'])->assertOk();
        $this->assertTrue(Hash::check($data['password'], $reader->fresh()->password));
        $this->assertSame(1, $reader->tokens()->count());
    }

    public function test_cart_selection_quantities_dates_owner_isolation_and_atomic_checkout(): void
    {
        $a = $this->account('12345678', 'owner');
        $b = $this->account('22345678', 'owner');
        $r = $this->account('32345678');
        $this->assertGreaterThan(5, Category::count());
        $this->getJson('/api/cart')->assertUnauthorized();
        foreach ([$a, $b, $a] as $i => $owner) {
            Book::create(['owner_id' => $owner->id, 'category_id' => Category::first()->id,
                'title' => 'Title '.$i, 'author' => 'A', 'quantity' => 3, 'price' => '2.50']);
        }
        Sanctum::actingAs($r);
        $this->getJson('/api/inventory')->assertForbidden();
        $this->postJson('/api/categories', ['name' => 'X'])->assertForbidden();
        $items = [];
        foreach ([1, 2, 3] as $id) {
            $items[] = $line = ['book_id' => $id, 'quantity' => $id, 'unit_price' => 2.5,
                'return_date' => today()->addDays($id)->toDateString()];
            $this->putJson('/api/cart/'.$id, $line)->assertOk();
        }
        $this->putJson('/api/cart/3', ['quantity' => 4] + $line)->assertUnprocessable();
        $this->getJson('/api/cart')->assertJsonCount(3, 'items');
        Sanctum::actingAs($a);
        $this->getJson('/api/cart')->assertJsonCount(0, 'items');
        $this->getJson('/api/inventory')->assertJsonCount(2, 'books');
        Sanctum::actingAs($r);
        $input = ['from_cart' => true, 'items' => array_slice($items, 0, 2),
            'delivery_address' => 'Damascus', 'payment_info' => 'cash'];
        Book::find(2)->update(['quantity' => 1]);
        $this->postJson('/api/orders', $input)->assertUnprocessable();
        $this->assertDatabaseCount('orders', 0);
        $this->assertDatabaseCount('cart_items', 3);
        Book::find(2)->update(['quantity' => 3, 'price' => 5]);
        $this->postJson('/api/orders', $input)->assertStatus(409);
        Book::find(2)->update(['price' => 2.5]);
        $this->postJson('/api/orders', $input)->assertCreated()->assertJsonCount(2, 'order_ids');
        $this->postJson('/api/orders', $input)->assertStatus(409);
        $this->assertDatabaseCount('orders', 2);
        $this->assertDatabaseHas('order_items', ['book_id' => 2, 'quantity' => 2, 'unit_price' => 2.5]);
        $this->getJson('/api/cart')->assertJsonCount(1, 'items')->assertJsonPath('items.0.book_id', 3);
        $this->deleteJson('/api/cart/3')->assertOk();
        $this->assertDatabaseCount('cart_items', 0);
        Sanctum::actingAs($b);
        $this->getJson('/api/orders')->assertJsonCount(1, 'orders');
        $id = DB::table('order_items')->where('book_id', 2)->value('order_id');
        $this->patchJson("/api/orders/$id/status", ['status' => 'sent'])->assertUnprocessable();
        $this->patchJson("/api/orders/$id/status", ['status' => 'preparing'])->assertOk();
        $this->patchJson("/api/orders/$id/status", ['status' => 'sent'])->assertOk();
        $this->patchJson("/api/orders/$id/status", ['status' => 'sent'])->assertOk();
        $this->assertEquals(1, Book::find(2)->quantity);
        $this->deleteJson('/api/books/2')->assertStatus(409);
        Sanctum::actingAs($a);
        $this->patchJson("/api/orders/$id/payment-status", ['payment_status' => 'paid'])->assertForbidden();
    }
}

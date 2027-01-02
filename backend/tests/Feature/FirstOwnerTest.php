<?php

namespace Tests\Feature;

use App\Models\User;
use App\Services\FirstOwner;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class FirstOwnerTest extends TestCase
{
    use RefreshDatabase;

    private array $codes = [];

    protected function setUp(): void
    {
        parent::setUp();
        Http::preventStrayRequests();
        config(['services.lending_sms.driver'=>'traccar', 'services.lending_sms.key'=>'test-only']);
        Http::fake(function ($req) {
            preg_match('/\d{5}/', $req['message'], $match);
            $this->codes[$req['to']] = $match[0];
            return Http::response(['success'=>1], 200);
        });
    }

    private function complete(string $phone, string $role): void
    {
        $code = $this->codes[$phone];
        $this->postJson('/api/auth/verify-otp', compact('phone','code'))
            ->assertOk()->assertJsonPath('user.role', $role);
    }

    public function test_only_the_invited_verified_number_can_become_the_first_owner(): void
    {
        $phone = '+12025550141';
        $other = '+12025550142';
        $this->assertTrue(FirstOwner::invite($phone));
        $this->assertDatabaseCount('users', 0);
        $this->postJson('/api/auth/register', ['phone'=>$other,'name'=>'Patron','email'=>'patron@example.test','password'=>'test-only-password','password_confirmation'=>'test-only-password'])->assertCreated();
        $this->complete($other, 'borrower');
        $this->postJson('/api/auth/register', ['name'=>'Library','email'=>'library@example.test','password_confirmation'=>'test-only-password', 'phone'=>$phone, 'password'=>'test-only-password'])->assertCreated();
        $this->postJson('/api/auth/verify-otp', ['phone'=>$phone,'code'=>'00000'])->assertUnprocessable();
        $this->assertFalse(User::whereRole('owner')->exists());
        $this->complete($phone, 'owner');
        $this->assertFalse(FirstOwner::invite('+12025550143'));
        $this->assertNotNull(User::whereRole('owner')->sole()->phone_verified_at);
    }

    public function test_expired_cancelled_or_showcase_invitations_cannot_give_owner_access(): void
    {
        $phone = '+12025550144';
        config(['app.showcase'=>true]);
        $this->assertFalse(FirstOwner::invite($phone));
        config(['app.showcase'=>false]);
        $this->assertTrue(FirstOwner::invite($phone));
        FirstOwner::cancel();
        $this->assertFalse(FirstOwner::claim($phone));
        $this->assertTrue(FirstOwner::invite($phone));
        $this->travel(25)->hours();
        $this->postJson('/api/auth/register', ['phone'=>$phone,'name'=>'Patron','email'=>'patron@example.test','password'=>'test-only-password','password_confirmation'=>'test-only-password'])->assertCreated();
        $this->complete($phone, 'borrower');
        $this->assertFalse(FirstOwner::invite($phone));
    }
}

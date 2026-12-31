<?php

namespace Tests\Feature;

use App\Models\User;
use Database\Seeders\ShowcaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class LaptopTest extends TestCase
{
    use RefreshDatabase;

    public function test_both_laptop_pages_use_unique_ids_and_real_login_by_default(): void
    {
        foreach (['/' => 'shelf.js', '/dashboard' => 'dashboard.js'] as $url => $script) {
            $page = $this->get($url)->assertOk()->assertSee($script)->assertDontSee('showcaseOwner');
            preg_match_all('/\sid="([^"]+)"/', $page->getContent(), $ids);
            $this->assertNotEmpty($ids[1]);
            $this->assertSame($ids[1], array_values(array_unique($ids[1])));
        }

        $this->postJson('/api/showcase/owner')->assertNotFound();
        $this->postJson('/api/showcase/borrower')->assertNotFound();
        $this->get('/dashboard-assets/Tajawal-Regular')->assertOk();
        $this->get('/dashboard-assets/unknown')->assertNotFound();
    }

    public function test_showcase_can_be_restarted_without_duplicating_data(): void
    {
        $this->seed(ShowcaseSeeder::class);
        $this->seed(ShowcaseSeeder::class);
        $this->assertDatabaseCount('users', 2);
        $this->assertDatabaseCount('categories', 10);
        $this->assertDatabaseCount('books', 24);
        $this->assertDatabaseCount('orders', 4);
        $this->assertTrue(User::all()->every(fn ($user) => $user->needs_password));
        $this->getJson('/api/books')->assertOk()->assertJsonCount(24, 'books');
    }

    public function test_the_optional_catalog_belongs_to_a_verified_owner_only(): void
    {
        $user = User::create(['name' => 'Reader', 'phone' => '+12025550144',
            'role' => 'borrower', 'password' => 'NotARealPassword-321']);
        $command = 'library:owner +12025550144 --catalog';
        $this->artisan($command)->assertExitCode(1);
        $this->assertDatabaseCount('books', 0);
        $user->update(['phone_verified_at' => now()]);
        $user->createToken('reader');
        $this->artisan($command)->expectsConfirmation('Grant owner access to Reader and add starter books?', 'yes')
            ->assertExitCode(0);
        $this->assertSame('owner', $user->fresh()->role);
        $this->assertSame(24, $user->books()->count());
        $this->assertDatabaseCount('orders', 0);
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_missing_gateway_cannot_claim_success_create_a_user_or_issue_a_pin(): void
    {
        Http::fake();
        config(['services.lending_sms.driver' => 'custom', 'services.lending_sms.url' => null,
            'services.lending_sms.key' => null, 'services.sms.url' => null, 'services.sms.key' => null]);
        $this->artisan('library:sms-status')->assertExitCode(1);
        $this->postJson('/api/auth/request-otp', ['phone' => '+12025550144'])->assertStatus(503);
        $this->assertDatabaseCount('otps', 0);
        $this->assertDatabaseCount('users', 0);
        Http::assertNothingSent();
        config(['services.lending_sms.driver' => 'smsgate', 'services.lending_sms.username' => 'test',
            'services.lending_sms.password' => 'test']);
        $this->artisan('library:sms-status')->assertExitCode(0);
        Http::assertNothingSent();
    }
}

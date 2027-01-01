<?php

namespace Tests\Feature;

use App\Models\Otp;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class TraccarOtpTest extends TestCase
{
    use RefreshDatabase;

    private const API = 'https://www.traccar.org/sms/';

    protected function setUp(): void
    {
        parent::setUp();
        Http::preventStrayRequests();
        config(['services.lending_sms.driver' => 'traccar', 'services.lending_sms.country_code' => '963',
            'services.lending_sms.key' => 'stub-device', 'services.lending_sms.url' => 'https://unused.example.test/']);
    }

    public function test_local_and_international_numbers_use_the_device_and_never_return_the_code(): void
    {
        Http::fake([self::API => Http::response(['success'=>1, 'failure'=>0], 200)]);
        foreach (['٠٩١٢٣٤٥٦٧٨' => '+963912345678', '+1 202 555 0144' => '+12025550144'] as $input => $phone) {
            $result = $this->postJson('/api/auth/request-otp', ['phone' => $input])
                ->assertOk()->assertJsonMissingPath('code')->assertJsonMissingPath('otp');
            $record = Otp::wherePhone($phone)->firstOrFail();
            Http::assertSent(function (Request $req) use ($phone, $record, $result) {
                if ($req['to'] !== $phone) return false;
                $this->assertSame(self::API, $req->url());
                $this->assertTrue($req->hasHeader('Authorization', 'stub-device'));
                $this->assertSame(1, preg_match('/\d{5}/', $req['message'], $code));
                $this->assertTrue(Hash::check($code[0], $record->otp));
                $this->assertStringNotContainsString($code[0], $result->getContent());
                return true;
            });
            $this->postJson('/api/auth/request-otp', compact('phone'))->assertStatus(429);
        }
        Http::assertSentCount(2);
    }

    public function test_no_gateway_access_without_the_device_token_or_in_showcase(): void
    {
        Http::fake();
        config(['services.lending_sms.key'=>null]);
        $this->postJson('/api/auth/request-otp', ['phone'=>'+12025550123'])->assertStatus(503);
        config(['services.lending_sms.key'=>'stub-device', 'app.showcase'=>true]);
        $this->postJson('/api/auth/request-otp', ['phone'=>'+12025550123'])->assertStatus(503);
        Http::assertNothingSent();
        $this->assertDatabaseCount('otps', 0);
    }

    public function test_failed_resend_does_not_replace_the_last_accepted_code(): void
    {
        Http::fake([self::API => Http::sequence()->push('', 200)->push(['error'=>'not registered'], 200)
            ->push(['success'=>0, 'failure'=>1, 'results'=>[['error'=>'NotRegistered']]], 200)
            ->push('<html>error</html>', 200, ['Content-Type'=>'text/html'])->push('Unauthorized', 401)]);
        $phone = '+12025550100';
        $this->postJson('/api/auth/request-otp', compact('phone'))->assertOk();
        $id = Otp::sole()->id;
        $this->travel(61)->seconds();
        for ($i=0; $i<4; $i++) {
            $this->postJson('/api/auth/request-otp', compact('phone'))->assertStatus(502);
            $this->assertSame($id, Otp::sole()->id);
        }
        Http::assertSentCount(5);
    }
}

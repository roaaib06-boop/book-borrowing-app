<?php

namespace Tests\Feature;

use App\Models\Book;
use App\Models\Order;
use App\Models\User;
use Database\Seeders\ShowcaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class LibraryTeamTest extends TestCase
{
    use RefreshDatabase;
    private User $owner;
    private User $reader;
    private User $employee;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(ShowcaseSeeder::class);
        $this->owner=User::whereRole('owner')->firstOrFail();
        $this->reader=User::whereRole('borrower')->firstOrFail();
        $this->employee=User::create(['role'=>'borrower','name'=>'Assistant','phone'=>'team-test',
            'phone_verified_at'=>now(),'password'=>'test-password']);
    }

    public function test_receipt_requires_dispatch_and_cannot_be_replayed(): void
    {
        $o=Order::whereStatus('pending')->firstOrFail();
        $path="/api/orders/$o->id/confirm-receipt";
        Sanctum::actingAs($this->reader);
        $this->postJson($path)->assertStatus(409);
        Sanctum::actingAs($this->owner);
        foreach (['preparing','sent'] as $status)
            $this->patchJson("/api/orders/$o->id/status",compact('status'))->assertOk();
        $book=$o->items->first()->book;
        $qty=$book->quantity;
        Sanctum::actingAs($this->employee);
        $this->postJson($path)->assertForbidden();
        Sanctum::actingAs($this->reader);
        $this->postJson($path,['payment_status'=>'paid'])->assertUnprocessable();
        $this->postJson($path)->assertOk()->assertJsonPath('order.status','received');
        $this->postJson($path)->assertStatus(409);
        $this->assertNotNull($o->fresh()->received_at);
        $this->assertSame('unpaid',$o->fresh()->payment_status);
        $this->assertSame($qty,$book->fresh()->quantity);
    }

    public function test_staff_and_assistant_are_scoped_and_revocation_is_immediate(): void
    {
        $account=$this->employee->id;
        $owner=$this->owner->id;
        $work="/api/work/$owner";
        $o=Order::whereStatus('pending')->firstOrFail();
        $job="$work/orders/$o->id";
        $other=User::create(['phone'=>'different-owner','name'=>'Other','password'=>'test-password','role'=>'owner']);
        Sanctum::actingAs($this->owner);
        $this->putJson('/api/team',['account'=>$account,'permissions'=>['owner']])->assertUnprocessable();
        $id=$this->putJson('/api/team',['account'=>$account,'permissions'=>['stock']])->assertOk()->json('members.0.id');
        $this->postJson('/api/assistant',compact('owner')+['question'=>'شو الكتب المتأخرة؟'])->assertJsonPath('results.0.tool','late');
        Sanctum::actingAs($this->employee);
        $this->getJson("$work/stock")->assertOk();
        $this->getJson("/api/work/$other->id/stock")->assertForbidden();
        $this->getJson("$work/orders")->assertForbidden();
        $this->postJson($job,['action'=>'sent'])->assertForbidden();
        $this->postJson('/api/assistant',compact('owner')+['question'=>'Overdue'])->assertForbidden();
        $this->postJson('/api/assistant',compact('owner')+['question'=>'ملخص اليوم'])->assertJsonCount(1,'results')->assertJsonPath('results.0.tool','low');
        $this->putJson('/api/team',['account'=>$account,'permissions'=>['dispatch']])->assertForbidden();
        Sanctum::actingAs($this->owner);
        $this->putJson('/api/team',['account'=>$account,'permissions'=>['dispatch']])->assertOk();
        Sanctum::actingAs($this->employee);
        $this->getJson("$work/orders")->assertOk()->assertJsonMissingPath('orders.0.delivery_address');
        $this->postJson($job,['action'=>'preparing'])->assertOk();
        $this->postJson($job,['action'=>'sent'])->assertOk();
        $this->postJson($job,['action'=>'received'])->assertUnprocessable();
        $this->patchJson("/api/orders/$o->id/payment-status",['payment_status'=>'paid'])->assertForbidden();
        Sanctum::actingAs($other);
        $this->deleteJson("/api/team/$id")->assertNotFound();
        Sanctum::actingAs($this->owner);
        $this->deleteJson("/api/team/$id")->assertOk();
        Sanctum::actingAs($this->employee);
        $this->getJson("$work/orders")->assertForbidden();
        $this->postJson('/api/assistant',compact('owner')+['question'=>'summary'])->assertForbidden();
    }

    public function test_bilingual_category_and_late_report(): void
    {
        Sanctum::actingAs($this->owner);
        $category=$this->postJson('/api/categories',['name'=>'Programming','name_ar'=>'برمجة','name_en'=>'Programming',
            'description_ar'=>'أمثلة عملية','description_en'=>'Worked examples'])->assertCreated()->json('category.id');
        $book=Book::whereOwnerId($this->owner->id)->orderByDesc('quantity')->first();
        $book->update(['category_id'=>$category]);
        foreach (['برمجة','programming'] as $q)
            $this->getJson('/api/books?category='.urlencode($q))->assertOk()->assertJsonPath('books.0.category.description_ar','أمثلة عملية');
        $line=Order::whereStatus('received')->firstOrFail()->items->first();
        $line->update(['return_date'=>today()->subDays(2)->toDateString()]);
        $day=today()->toDateString();
        $this->getJson("/api/report?from=$day&to=$day")->assertOk()->assertJsonPath('overdue.0.days',2);
    }

    public function test_recovery_requires_verified_mail_consumes_code_and_revokes_sessions(): void
    {
        $email='recover@example.test';
        $u=$this->reader;
        $u->forceFill(['email'=>$email])->save();
        $u->createToken('previous');
        $root='/api/auth/recovery';
        $this->postJson("$root/request",compact('email'))->assertStatus(503);
        config(['mail.default'=>'smtp','mail.mailers.smtp'=>['transport'=>'array']]);
        $this->postJson("$root/request",compact('email'))->assertOk();
        $this->assertDatabaseCount('email_recoveries',0);
        $this->travel(61)->seconds();
        $u->forceFill(['email_verified_at'=>now()])->save();
        $this->postJson("$root/request",compact('email'))->assertOk()->assertJsonMissingPath('code');
        $message=Mail::mailer()->getSymfonyTransport()->messages()->last()->getOriginalMessage();
        $this->assertSame($email,$message->getTo()[0]->getAddress());
        preg_match('/\d{6}/',$message->getTextBody(),$match);
        $code=$match[0];
        $this->assertDatabaseMissing('email_recoveries',compact('code'));
        $this->postJson("$root/request",compact('email'))->assertStatus(429);
        $this->postJson("$root/verify",['email'=>$email,'code'=>'000000'])->assertUnprocessable();
        $ticket=$this->postJson("$root/verify",compact('email','code'))->assertOk()->json('ticket');
        $this->postJson("$root/verify",compact('email','code'))->assertUnprocessable();
        $body=compact('email','ticket')+['password'=>'New-password-56'];
        $this->postJson("$root/complete",$body)->assertUnprocessable();
        $body['password_confirmation']=$body['password'];
        $this->postJson("$root/complete",$body)->assertOk()->assertJsonMissingPath('token');
        $this->postJson("$root/complete",$body)->assertUnprocessable();
        $this->assertTrue(Hash::check($body['password'],$u->fresh()->password));
        $this->assertCount(0,$u->tokens()->get());
        $this->travel(61)->seconds();
        $this->postJson("$root/request",compact('email'))->assertOk();
        DB::table('email_recoveries')->update(['expires_at'=>now()->subMinute(),'code'=>Hash::make($code)]);
        $this->postJson("$root/verify",compact('email','code'))->assertUnprocessable();
    }
}

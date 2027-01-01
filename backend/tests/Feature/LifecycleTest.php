<?php

namespace Tests\Feature;

use App\Models\Order;
use App\Models\User;
use Database\Seeders\ShowcaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class LifecycleTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(ShowcaseSeeder::class);
    }

    public function test_borrower_cannot_edit_or_manage_and_outsiders_cannot_read(): void
    {
        $o=Order::firstOrFail();
        $url="/api/orders/$o->id";
        $line=$o->items->first()->id;
        Sanctum::actingAs(User::whereRole('borrower')->first());
        $this->getJson($url)->assertOk();
        $this->putJson($url,['delivery_address'=>'changed'])->assertForbidden();
        $this->deleteJson($url)->assertForbidden();
        $this->patchJson("$url/status",['status'=>'received'])->assertForbidden();
        $this->patchJson("$url/payment-status",['payment_status'=>'paid'])->assertForbidden();
        $this->postJson("$url/items/$line/return")->assertForbidden();
        foreach (['owner','borrower'] as $role) {
            Sanctum::actingAs(User::create(['name'=>'other','phone'=>'other-'.$role,'password'=>'testing-only','role'=>$role]));
            $this->getJson('/api/orders')->assertJsonCount(0,'orders');
            $this->getJson($url)->assertForbidden();
            $this->patchJson("$url/status",['status'=>'preparing'])->assertForbidden();
            $this->deleteJson($url)->assertForbidden();
        }
        $this->assertSame('pending',$o->fresh()->status);
    }

    public function test_stock_changes_once_each_way_and_extension_requires_owner(): void
    {
        $o=Order::firstOrFail();
        $line=$o->items->first();
        $book=$line->book;
        $qty=$book->quantity;
        $url="/api/orders/$o->id";
        $item="$url/items/$line->id";
        $owner=User::whereRole('owner')->first();
        Sanctum::actingAs($owner);
        $this->patchJson("$url/status",['status'=>'sent'])->assertUnprocessable();
        foreach (['preparing','sent','sent','received'] as $status) {
            $this->patchJson("$url/status",compact('status'))->assertOk();
        }
        $this->patchJson("$url/status",['status'=>'preparing'])->assertUnprocessable();
        $this->assertEquals($qty-1,$book->fresh()->quantity);
        Sanctum::actingAs(User::whereRole('borrower')->first());
        $new=today()->addDays(18)->toDateString();
        $this->postJson("$item/extension",['approve'=>true])->assertForbidden();
        $this->postJson("$item/extension",['requested_date'=>$new])->assertOk();
        $this->assertSame($line->return_date,$line->fresh()->return_date);
        Sanctum::actingAs($owner);
        $this->postJson("$item/extension",['approve'=>true])->assertOk();
        $this->assertSame($new,$line->fresh()->return_date);
        $this->postJson("$item/return")->assertOk();
        $this->postJson("$item/return")->assertOk();
        $this->assertEquals($qty,$book->fresh()->quantity);
        $this->assertNotNull($line->fresh()->returned_at);
    }

    public function test_bilingual_normalized_search_returns_the_same_books(): void
    {
        $en=$this->getJson('/api/books?category=Novels')->assertOk()->json('books');
        $this->assertNotEmpty($en);
        foreach (['روايات','رِوَايَات','novels'] as $query) {
            $ar=$this->getJson('/api/books?search='.urlencode($query))->assertOk()->json('books');
            $this->assertSame(array_column($en,'id'),array_column($ar,'id'));
        }
        $this->getJson('/api/books?per_page=2')->assertJsonCount(2,'books');
        $this->getJson('/api/books?max_price=-1')->assertUnprocessable();
    }
}

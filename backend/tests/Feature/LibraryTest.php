<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class LibraryTest extends TestCase
{
    use RefreshDatabase;

    public function test_personal_shelf_date_filters_and_role_alerts(): void
    {
        $owner = User::create(['role'=>'owner','name'=>'A','phone'=>'10000000','password'=>'dummy123']);
        $reader = User::create(['role'=>'borrower','name'=>'B','phone'=>'20000000','password'=>'dummy123']);
        $other = User::create(['role'=>'owner','name'=>'C','phone'=>'30000000','password'=>'dummy123']);
        $category = DB::table('categories')->where('name', 'History')->value('id');
        foreach ([$owner,$other] as $user) {
            DB::table('books')->insert(['owner_id'=>$user->id,'category_id'=>$category,'title'=>'Book','author'=>'A','quantity'=>5]);
        }
        $this->getJson('/api/favorites')->assertUnauthorized();
        $this->actingAs($reader,'sanctum');
        $this->putJson('/api/favorites/1')->assertOk();
        $this->putJson('/api/favorites/1')->assertOk();
        $this->getJson('/api/favorites')->assertJsonCount(1,'books');
        $this->actingAs($owner,'sanctum')->getJson('/api/favorites')->assertJsonCount(0,'books');
        $this->actingAs($reader,'sanctum')->deleteJson('/api/favorites/1')->assertOk();
        $this->getJson('/api/favorites')->assertJsonCount(0,'books');

        foreach (['pending','received','sent'] as $status) {
            $id = DB::table('orders')->insertGetId(['borrower_id'=>$reader->id,'status'=>$status,'created_at'=>$status==='sent'?now()->subDays(3):now()]);
            foreach ([1,2] as $book) {
                DB::table('order_items')->insert(['order_id'=>$id,'book_id'=>$book,'quantity'=>$book,'return_date'=>today()->addDays($book)->toDateString()]);
            }
        }
        $this->getJson('/api/alerts')->assertJsonCount(4,'alerts')->assertJsonPath('alerts.0.days',1);
        $this->actingAs($owner,'sanctum')->getJson('/api/alerts')->assertJsonCount(1,'alerts');
        $path='/api/report?from='.today()->toDateString().'&to='.today()->toDateString();
        $this->getJson($path)->assertOk()->assertJsonCount(2,'orders')->assertJsonCount(1,'books')->assertJsonPath('books.0.copies',1);
        $this->actingAs($reader,'sanctum')->getJson($path)->assertJsonCount(2,'books')->assertJsonPath('books.0.copies',2);
        $this->getJson('/api/report?from=2026-01-02&to=2026-01-01')->assertUnprocessable();
    }
}

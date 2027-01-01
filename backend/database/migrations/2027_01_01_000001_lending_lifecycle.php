<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('categories', function (Blueprint $t) {
            $t->string('name_ar')->nullable();
            $t->string('name_en')->nullable();
            $t->foreignId('owner_id')->nullable()->constrained('users')->nullOnDelete();
        });
        foreach (['Novels'=>'روايات','History'=>'تاريخ','Science'=>'علوم','Technology'=>'تقنية',
            'Philosophy'=>'فلسفة','Poetry'=>'شعر','Biography'=>'سير ذاتية','Children'=>'أطفال',
            'Arts'=>'فنون','Business'=>'أعمال'] as $en => $ar) {
            DB::table('categories')->whereRaw('LOWER(name) = ?', [strtolower($en)])->orWhere('name',$ar)
                ->update(['name_ar'=>$ar, 'name_en'=>$en]);
        }
        Schema::table('books', function (Blueprint $t) {
            $t->string('isbn', 13)->nullable()->index();
            $t->index(['owner_id','category_id']);
        });
        Schema::table('orders', function (Blueprint $t) {
            $t->timestamp('sent_at')->nullable();
            $t->timestamp('received_at')->nullable();
            $t->index(['borrower_id','status','created_at']);
        });
        Schema::table('order_items', function (Blueprint $t) {
            $t->string('book_title')->nullable();
            $t->timestamp('returned_at')->nullable();
            $t->date('extension_requested')->nullable();
            $t->index(['book_id','returned_at']);
        });
        DB::table('order_items')->update(['book_title'=>DB::raw('(SELECT title FROM books WHERE books.id=order_items.book_id)')]);
        Schema::create('holds', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->foreignId('book_id')->constrained()->cascadeOnDelete();
            $t->string('kind'); // waiting, reserved or watch
            $t->timestamp('expires_at')->nullable();
            $t->timestamps();
            $t->unique(['book_id','user_id']);
            $t->index(['book_id','kind','expires_at']);
        });
        Schema::create('notices', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->string('event');
            $t->string('detail');
            $t->string('dedup')->nullable()->unique();
            $t->timestamp('read_at')->nullable();
            $t->timestamps();
            $t->index(['user_id','read_at','id']);
        });
        Schema::table('users', function (Blueprint $t) {
            $t->string('email')->nullable()->unique();
            $t->timestamp('email_verified_at')->nullable();
            $t->string('google_id')->nullable()->unique();
            $t->string('address',500)->nullable();
            $t->text('avatar')->nullable();
            $t->json('preferences')->nullable();
            $t->boolean('two_factor')->default(false);
            $t->timestamp('disabled_at')->nullable();
            $t->timestamp('consented_at')->nullable();
        });
        Schema::table('otps',function(Blueprint $t) {
            $t->string('purpose')->default('login');
            $t->unsignedBigInteger('account_id')->nullable();
        });
        Schema::create('reading_entries',function(Blueprint $t){
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->foreignId('book_id')->constrained()->cascadeOnDelete();
            $t->string('shelf',60)->nullable();
            $t->unsignedSmallInteger('progress')->default(0);
            $t->text('note')->nullable();
            $t->unsignedTinyInteger('rating')->nullable();
            $t->text('review')->nullable();
            $t->boolean('shared')->default(false);
            $t->timestamp('viewed_at')->nullable();
            $t->timestamp('finished_at')->nullable();
            $t->timestamps();
            $t->unique(['user_id','book_id']);
            $t->index(['book_id','shared']);
        });
        Schema::create('library_messages',function(Blueprint $t){
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->foreignId('owner_id')->constrained('users')->cascadeOnDelete();
            $t->foreignId('book_id')->nullable()->constrained()->nullOnDelete();
            $t->string('type',25);
            $t->text('body');
            $t->unsignedTinyInteger('rating')->nullable();
            $t->text('reply')->nullable();
            $t->timestamps();
            $t->index(['owner_id','created_at']);
        });
    }

    public function down(): void
    {
        foreach (['library_messages','reading_entries','notices','holds'] as $name) Schema::dropIfExists($name);
        Schema::table('otps', fn(Blueprint $t)=>$t->dropColumn(['purpose','account_id']));
        Schema::table('users', function(Blueprint $t){
            $t->dropUnique(['email']);
            $t->dropUnique(['google_id']);
            $t->dropColumn(['email','email_verified_at','google_id','address','avatar','preferences','two_factor','disabled_at','consented_at']);
        });
        Schema::table('order_items',function(Blueprint $t){
            $t->dropIndex(['book_id','returned_at']);
            $t->dropColumn(['book_title','returned_at','extension_requested']);
        });
        Schema::table('orders',function(Blueprint $t){
            $t->dropIndex(['borrower_id','status','created_at']);
            $t->dropColumn(['sent_at','received_at']);
        });
        Schema::table('books',function(Blueprint $t){
            $t->dropIndex(['owner_id','category_id']);
            $t->dropIndex(['isbn']);
            $t->dropColumn('isbn');
        });
        Schema::table('categories',function(Blueprint $t){
            $t->dropConstrainedForeignId('owner_id');
            $t->dropColumn(['name_ar','name_en']);
        });
    }
};

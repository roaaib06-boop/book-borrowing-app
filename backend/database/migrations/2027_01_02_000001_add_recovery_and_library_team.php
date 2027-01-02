<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::table('users',fn(Blueprint $t)=>$t->string('pending_email')->nullable());
        Schema::table('otps',fn(Blueprint $t)=>$t->string('reader_email')->nullable());
        Schema::table('categories',function(Blueprint $t){
            $t->text('description_ar')->nullable();
            $t->text('description_en')->nullable();
        });
        Schema::create('email_recoveries',function(Blueprint $t){
            $t->foreignId('user_id')->primary()->constrained()->cascadeOnDelete();
            $t->string('binding');
            $t->string('code')->nullable();
            $t->string('ticket')->nullable();
            $t->unsignedTinyInteger('attempts')->default(0);
            $t->timestamp('expires_at');
            $t->timestamp('created_at');
        });
        Schema::create('library_staff',function(Blueprint $t){
            $t->id();
            $t->foreignId('owner_id')->constrained('users')->cascadeOnDelete();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->json('permissions');
            $t->timestamps();
            $t->unique(['owner_id','user_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('library_staff');
        Schema::dropIfExists('email_recoveries');
        Schema::table('categories',fn(Blueprint $t)=>$t->dropColumn(['description_ar','description_en']));
        Schema::table('otps',fn(Blueprint $t)=>$t->dropColumn('reader_email'));
        Schema::table('users',fn(Blueprint $t)=>$t->dropColumn('pending_email'));
    }
};

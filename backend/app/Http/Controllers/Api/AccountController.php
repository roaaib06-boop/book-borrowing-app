<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Book;
use App\Models\User;
use App\Services\Circulation;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Str;

class AccountController extends Controller
{
    private function confirm(Request $r)
    {
        $u=$r->user();
        abort_if(config('app.showcase'),403);
        $pw=$r->validate(['current_password'=>'required|string|max:72'])['current_password'];
        abort_if($u->needs_password || !Hash::check($pw,$u->password),422,'كلمة المرور الحالية غير صحيحة.');
        return $u;
    }

    public function profile(Request $r)
    {
        $d=$r->validate(['name'=>'sometimes|required|string|max:100','address'=>'nullable|string|max:500',
            'preferences'=>'sometimes|array:lang,tone,size,goal,notifications,history',
            'preferences.lang'=>'sometimes|in:ar,en','preferences.tone'=>'sometimes|in:night,sage,rose',
            'preferences.goal'=>'sometimes|integer|between:1,999','preferences.size'=>'sometimes|in:100,110,120',
            'preferences.history'=>'sometimes|boolean','preferences.notifications'=>'sometimes|boolean',
            'avatar'=>'nullable|string|max:60000','two_factor'=>'sometimes|boolean']);
        if (isset($d['avatar'])) {
            abort_unless(str_starts_with($d['avatar'],'data:image/jpeg;base64,'),422);
            $bytes=base64_decode(substr($d['avatar'],23),true);
            $img=$bytes?@getimagesizefromstring($bytes):false;
            abort_unless($img && $img[2]===IMAGETYPE_JPEG && max($img[0],$img[1])<=512,422);
        }
        $u=$r->user();
        if (isset($d['two_factor']) && $u->two_factor!==(bool)$d['two_factor']) {
            $this->confirm($r);
            abort_if($d['two_factor'] && !app(\App\Services\OtpService::class)->configured(),503,'خدمة الرسائل غير مفعّلة في هذه النسخة.');
            DB::table('otps')->where('account_id',$u->id)->delete();
            $u->tokens()->whereKeyNot($u->currentAccessToken()->getKey())->delete();
        }
        if (isset($d['preferences'])) {
            $d['preferences']=array_replace($u->preferences??[],$d['preferences']);
            if (!($d['preferences']['history']??true))
                DB::table('reading_entries')->where('user_id',$u->id)->update(['viewed_at'=>null]);
        }
        $u->forceFill($d)->save();
        return ['user'=>$u->fresh()];
    }

    public function phone(Request $r, AuthController $auth)
    {
        $u=$this->confirm($r);
        $phone=$auth->phone($r);
        abort_if(User::wherePhone($phone)->exists(),422,'الرقم مسجّل. استخدم تسجيل الدخول.');
        if (!$r->filled('code')) return $auth->send($phone,null,'phone',$u->id);
        $auth->consume($r,$phone,'phone',$u->id);
        DB::transaction(function () use ($u,$phone) {
            DB::table('otps')->where('account_id',$u->id)->delete();
            $u->tokens()->whereKeyNot($u->currentAccessToken()->getKey())->delete();
            $u->update(['phone'=>$phone,'phone_verified_at'=>now()]);
        });
        return ['user'=>$u];
    }

    public function email(Request $r)
    {
        $u=$this->confirm($r);
        $d=$r->validate(['email'=>'required|email|max:254','code'=>'nullable|digits:6']);
        $email=mb_strtolower($d['email']);
        abort_if(User::whereEmail($email)->whereKeyNot($u->id)->exists(),422);
        $key='verify-mail:'.$u->id;
        if (isset($d['code'])) {
            $record=Cache::get($key);
            abort_unless($record && $record[0]===$email && Hash::check((string)$d['code'],$record[1]),422,'رمز التحقق غير صحيح أو منتهي الصلاحية.');
            abort_unless(Cache::pull($key)===$record,422);
            $u->forceFill(['email'=>$email,'pending_email'=>null,'email_verified_at'=>now(),'google_id'=>null])->save();
            return ['user'=>$u];
        }
        abort_unless(config('mail.default')==='smtp' && config('mail.mailers.smtp.host'),503,'اضبط خدمة البريد أولاً.');
        abort_unless(Cache::add($key.':limit',true,60),429);
        $code=(string)random_int(100000,999999);
        try {
            Mail::raw("وَرَق · رمز تأكيد بريدك $code\nصالح لمدة 10 دقائق.",fn($m)=>$m->to($email)->subject('وَرَق'));
        } catch (\Throwable) { abort(502,'تعذّر إرسال الرسالة.'); }
        Cache::put($key,[$email,Hash::make($code)],600);
        return ['sent'=>true];
    }

    public function sessions(Request $r)
    {
        return ['current'=>$r->user()->currentAccessToken()->getKey(),
            'sessions'=>$r->user()->tokens()->where(fn($q)=>$q->whereNull('expires_at')->orWhere('expires_at','>',now()))
                ->latest('id')->get(['id','name','last_used_at','created_at','expires_at'])];
    }

    public function revoke(Request $r)
    {
        $d=$r->validate(['id'=>'required_without:all|integer','all'=>'sometimes|accepted']);
        $tokens=$r->user()->tokens();
        if (isset($d['id'])) $tokens->whereKey($d['id']);
        return ['revoked'=>$tokens->delete()];
    }

    public function close(Request $r)
    {
        $u=$this->confirm($r);
        $permanent=$r->validate(['action'=>'required|in:disable,delete'])['action']==='delete';
        abort_unless($u->role==='borrower',403);
        return DB::transaction(function () use ($u,$permanent) {
            $u=User::lockForUpdate()->findOrFail($u->id);
            abort_if($u->orders()->where(fn($q)=>$q->where('payment_status','unpaid')->orWhere('status','!=','received')
                ->orWhereHas('items',fn($i)=>$i->whereNull('returned_at')))->exists(),409,'أكمل الإرجاع والدفع أولاً.');
            $books=DB::table('holds')->where('user_id',$u->id)->pluck('book_id');
            DB::table('holds')->where('user_id',$u->id)->delete();
            foreach(Book::whereIn('id',$books)->orderBy('id')->lockForUpdate()->get() as $book) Circulation::release($book);
            $u->tokens()->delete();
            DB::table('otps')->where('account_id',$u->id)->delete();
            DB::table('library_staff')->where('user_id',$u->id)->delete();
            DB::table('email_recoveries')->where('user_id',$u->id)->delete();
            $u->disabled_at=now();
            if ($permanent) {
                foreach (['favorites','cart_items','notices','reading_entries','library_messages'] as $table)
                    DB::table($table)->where('user_id',$u->id)->delete();
                // Preserve anonymized financial counts instead of cascading through the library's orders.
                $u->orders()->update(['delivery_address'=>null,'payment_info'=>null]);
                $u->forceFill(['phone'=>'closed-'.Str::uuid(),'email'=>null,'pending_email'=>null,'google_id'=>null,'address'=>null,
                    'avatar'=>null,'preferences'=>null,'password'=>Str::random(48),'name'=>'—','remember_token'=>null,
                    'phone_verified_at'=>null,'email_verified_at'=>null,'consented_at'=>null]);
            }
            $u->save();
            return ['closed'=>true];
        },3);
    }
}

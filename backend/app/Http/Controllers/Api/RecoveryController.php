<?php

namespace App\Http\Controllers\Api;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Str;

class RecoveryController
{
    private const INVALID='رمز التحقق غير صحيح أو منتهي الصلاحية.';

    private function account(Request $r): ?User
    {
        $email=Str::lower($r->validate(['email'=>'required|string|email|max:254'])['email']);
        return User::whereEmail($email)->whereNotNull('email_verified_at')->whereNull('disabled_at')->lockForUpdate()->first();
    }

    private function binding(User $u): string
    {
        return hash('sha256',json_encode([$u->id,$u->email,$u->phone,$u->password,$u->email_verified_at]));
    }

    public function send(Request $r)
    {
        abort_unless(config('mail.default')==='smtp',503,'خدمة البريد غير مفعّلة على الخادم.');
        $email=Str::lower($r->validate(['email'=>'required|string|email|max:254'])['email']);
        abort_unless(RateLimiter::attempt('recover:'.hash('sha256',$email),1,fn()=>true,60),429);
        $code=(string)random_int(100000,999999);
        $hash=Hash::make($code);
        $user=DB::transaction(function () use($r,$hash){
            $u=$this->account($r);
            if ($u) DB::table('email_recoveries')->updateOrInsert(['user_id'=>$u->id],[
                'binding'=>$this->binding($u),'code'=>$hash,'ticket'=>null,'attempts'=>0,
                'expires_at'=>now()->addMinutes(10),'created_at'=>now(),
            ]);
            return $u;
        },3);
        if ($user) {
            try {
                Mail::raw("رمز استعادة كلمة مرور ورق هو $code\nصالح لعشر دقائق. لا تشاركه مع أحد.",
                    fn($m)=>$m->to($user->email)->subject('ورق · استعادة كلمة المرور'));
            } catch (\Throwable) {
                DB::table('email_recoveries')->where('user_id',$user->id)->where('code',$hash)->delete();
                abort(503,'تعذّر إرسال البريد. حاول لاحقاً.');
            }
        }
        return ['retry_after'=>60,'expires_in'=>600];
    }

    private function challenge(?User $u)
    {
        abort_unless($u,422,self::INVALID);
        $q=DB::table('email_recoveries')->where('user_id',$u->id)->where('binding',$this->binding($u))
            ->where('expires_at','>',now());
        $row=$q->lockForUpdate()->first();
        abort_unless($row,422,self::INVALID);
        return [$q,$row];
    }

    public function verify(Request $r)
    {
        $code=$r->validate(['code'=>'required|string|digits:6'])['code'];
        $ticket=DB::transaction(function () use($r,$code){
            [$q,$row]=$this->challenge($this->account($r));
            abort_unless($row->code,422,self::INVALID);
            if (!Hash::check($code,$row->code)) {
                if ($row->attempts>=4) $q->delete();
                else $q->increment('attempts');
                return null;
            }
            $ticket=Str::random(64);
            $q->update(['code'=>null,'ticket'=>hash('sha256',$ticket),'expires_at'=>now()->addMinutes(5)]);
            return $ticket;
        },3);
        abort_unless($ticket,422,self::INVALID);
        return ['ticket'=>$ticket,'expires_in'=>300];
    }

    public function complete(Request $r)
    {
        $data=$r->validate(['ticket'=>'required|string|size:64','password'=>'required|string|confirmed|min:8|max:72']);
        return DB::transaction(function () use($r,$data){
            $u=$this->account($r);
            [$q,$row]=$this->challenge($u);
            abort_unless($row->ticket && hash_equals($row->ticket,hash('sha256',$data['ticket'])),422,self::INVALID);
            $q->delete();
            $u->password=$data['password'];
            $u->needs_password=false;
            $u->save();
            $u->tokens()->delete();
            DB::table('otps')->where('account_id',$u->id)->delete();
            return ['reset'=>true];
        },3);
    }
}

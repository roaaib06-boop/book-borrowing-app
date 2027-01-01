<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Middleware\BrowserToken;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;

class GoogleController extends Controller
{
    public static function enabled(): bool
    {
        return !config('app.showcase') && filled(config('services.google.id')) && filled(config('services.google.secret'))
            && filled(config('services.google.redirect'));
    }

    public function start(Request $r)
    {
        abort_unless(self::enabled(),404);
        $owner=$r->boolean('owner');
        $state=Str::random(48);
        $verifier=Str::random(64);
        Cache::put('google:'.$state,[$verifier,$owner],300);
        $params=['client_id'=>config('services.google.id'),'response_type'=>'code','scope'=>'openid email',
            'redirect_uri'=>config('services.google.redirect'),'state'=>$state,'prompt'=>'select_account',
            'code_challenge'=>rtrim(strtr(base64_encode(hash('sha256',$verifier,true)),'+/','-_'),'='),
            'code_challenge_method'=>'S256'];
        return redirect()->away('https://accounts.google.com/o/oauth2/v2/auth?'.http_build_query($params))
            ->cookie(cookie('waraq_flow',$state,5,'/api/google',null,$r->isSecure(),true,false,'lax'));
    }

    public function finish(Request $r)
    {
        abort_unless(self::enabled(),404);
        $state=(string)$r->query('state');
        abort_unless(strlen($state)===48 && hash_equals((string)$r->cookie('waraq_flow'),$state),403);
        $flow=Cache::pull('google:'.$state);
        abort_unless($flow,403);
        [$verifier,$owner]=$flow;
        $fail=fn()=>redirect(($owner?'/dashboard':'/').'?signin=phone');
        if (!$r->filled('code')) return $fail();
        try {
            $access=Http::asForm()->timeout(8)->withoutRedirecting()->post('https://oauth2.googleapis.com/token',[
                'client_id'=>config('services.google.id'),'client_secret'=>config('services.google.secret'),
                'redirect_uri'=>config('services.google.redirect'),'grant_type'=>'authorization_code',
                'code_verifier'=>$verifier,'code'=>$r->query('code')])->throw()->json('access_token');
            if (!$access) return $fail();
            $info=Http::withToken($access)->timeout(8)->withoutRedirecting()
                ->get('https://openidconnect.googleapis.com/v1/userinfo')->throw()->json();
        } catch (\Throwable) { return $fail(); }
        if (($info['email_verified']??false)!==true || empty($info['email']) || empty($info['sub'])) return $fail();

        // Never create a second identity. Only verified, previously enrolled addresses may link.
        $u=User::whereEmail(mb_strtolower($info['email']))->whereNotNull('email_verified_at')->whereNull('disabled_at')->first();
        if (!$u || $u->two_factor || ($u->google_id && $u->google_id!==$info['sub'])) return $fail();
        if (!$u->google_id) {
            if (!str_ends_with($u->email,'@gmail.com') && empty($info['hd'])) return $fail();
            if (User::where('google_id',$info['sub'])->exists()) return $fail();
            $u->google_id=$info['sub'];
            $u->save();
        }
        $token=AuthController::issue($u,$r)['token'];
        return redirect($u->role==='owner'?'/dashboard':'/')->cookie(BrowserToken::cookie($r,$u->role,$token,false));
    }
}

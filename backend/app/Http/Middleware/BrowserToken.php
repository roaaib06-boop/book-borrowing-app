<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Crypt;

class BrowserToken
{
    // Only same-origin requests with an explicit web client header can use the cookie.
    public function handle(Request $r,Closure $next)
    {
        $role=$r->header('X-Waraq');
        if (!$r->bearerToken() && in_array($role,['borrower','owner'],true)
            && $r->header('Origin',$r->getSchemeAndHttpHost())===$r->getSchemeAndHttpHost()
            && $r->header('Sec-Fetch-Site','same-origin')==='same-origin'
            && ($cookie=$r->cookie(self::name($role)))) {
            try { $r->headers->set('Authorization','Bearer '.Crypt::decryptString($cookie)); }
            catch (\Illuminate\Contracts\Encryption\DecryptException) {}
        }
        return $next($r);
    }

    private static function name(string $role): string
    {
        return 'waraq_'.(config('app.showcase')?'demo_':'live_').$role;
    }

    public static function cookie(Request $r,string $role,string $token,bool $remember)
    {
        return cookie(self::name($role),Crypt::encryptString($token),$remember?20160:0,'/api',null,
            $r->isSecure(),true,false,'strict');
    }

    public function remember(Request $r)
    {
        $u=$r->user();
        $remember=$r->boolean('remember') && !config('app.showcase');
        if ($remember) $u->currentAccessToken()->forceFill(['expires_at'=>now()->addDays(14)])->save();
        return response()->json(['saved'=>true])->cookie(self::cookie($r,$u->role,$r->bearerToken(),$remember));
    }
}

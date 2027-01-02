<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\OtpService;
use App\Services\FirstOwner;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Support\Facades\RateLimiter;

class AuthController extends Controller
{
    public function __construct(private OtpService $otpService) {}

    public function phone(Request $request): string
    {
        $input = $request->validate(['phone' => ['required', 'string', 'max:32']])['phone'];
        $number = preg_replace('/[\s().-]/u', '', strtr($input, array_combine(
            preg_split('//u', '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹', -1, PREG_SPLIT_NO_EMPTY),
            str_split('01234567890123456789')
        )));
        $number = preg_replace('/^00/', '+', $number);
        abort_unless(preg_match('/^(?:\+[1-9]\d{7,14}|\d{8,15})$/D', $number), 422, 'تحقق من رقم الموبايل.');
        $prefix = config('services.lending_sms.country_code');
        if (ltrim((string)$prefix,'+')==='963') {
            if (preg_match('/^9639\d{8}$/D',$number)) $number='+'.$number;
            if (preg_match('/^9\d{8}$/D',$number)) $number='0'.$number;
            if (str_starts_with($number,'+963') || !str_starts_with($number,'+'))
                abort_unless(preg_match('/^(?:\+963|0)9\d{8}$/D',$number),422,'تحقق من الرقم ومفتاح البلد.');
        }
        if ($prefix) {
            $international = '+'.ltrim($prefix, '+');
            $local = str_starts_with($number, $international) ? '0'.substr($number, strlen($international)) : $number;
            if (preg_match('/^0[1-9]\d+$/D', $local)) {
                $full = $international.substr($local, 1);
                // Keep accounts originally registered with a local phone number.
                return User::where('phone', $local)->exists() ? $local : $full;
            }
        }
        return $number;
    }

    public function register(Request $request)
    {
        $phone = $this->phone($request);
        $data = $request->validate([
            'name' => ['required', 'string', 'max:100'],
            'email'=>['required','string','email','max:254'],
            'password' => ['required', 'string','confirmed','min:8','max:72'],
            'role' => ['sometimes', 'in:borrower'],
        ]);
        abort_if(User::where('phone', $phone)->exists(), 422, 'الرقم مسجّل. استخدم تسجيل الدخول.');
        $data['email']=Str::lower($data['email']);
        abort_if(User::whereEmail($data['email'])->exists(),422,'هذا البريد مرتبط بحساب آخر.');
        return $this->send($phone, $data);
    }

    public function requestOtp(Request $request)
    {
        $phone=$this->phone($request);
        $purpose=$request->validate(['purpose'=>'sometimes|required|in:login,reset,reactivate'])['purpose']??'login';
        $user=User::wherePhone($phone)->first();
        if ($purpose!=='login' || $request->boolean('existing_only')) abort_unless($user,422,'تحقق من الرقم المسجّل.');
        if ($purpose==='reactivate') abort_unless($user->disabled_at,422);
        elseif ($user?->disabled_at) abort(422,'الحساب معطّل. اختر إعادة التفعيل.');
        if ($user?->two_factor && $purpose!=='reset') {
            abort_unless($request->filled('password'),422,'اختر طريقة كلمة المرور ثم أدخل رمز التحقق.');
            $this->checkPassword($request,$user);
        }
        return $this->send($phone,null,$purpose,$user?->id);
    }

    public function send(string $phone, ?array $registration = null, string $purpose="login", ?int $account=null)
    {
        if (!$this->otpService->configured()) {
            return response()->json(['message' => 'خدمة الرسائل غير مفعّلة في هذه النسخة. تواصل مع إدارة المكتبة.'], 503);
        }
        $key = 'sms:'.hash('sha256', $phone);
        if (!RateLimiter::attempt($key, 1, fn () => true, 60)) {
            return response()->json(['message' => 'انتظر قبل إعادة الإرسال.'], 429)
                ->header('Retry-After', RateLimiter::availableIn($key));
        }
        if (!$this->otpService->send($phone, $registration, $purpose, $account)) {
            RateLimiter::clear($key);
            return response()->json(['message' => 'تعذّر إرسال الرسالة. تحقق من اتصال خدمة الرسائل.'], 502);
        }
        return response()->json(['message' => 'تم إرسال الرمز.', 'retry_after' => 60], $registration ? 201 : 200);
    }

    public function consume(Request $request,string $phone,string $purpose,?int $id)
    {
        $code = $request->validate(['code' => ['required', 'string', 'regex:/^[0-9]{5}$/D']])['code'];
        $key = 'verify:'.hash('sha256', $phone);
        abort_if(RateLimiter::tooManyAttempts($key, 5), 429, 'محاولات كثيرة. أعد المحاولة لاحقًا.');
        RateLimiter::hit($key, 600);
        $otp=$this->otpService->consume($phone,$code,$purpose,$id);
        abort_unless($otp,422,'رمز التحقق غير صحيح أو منتهي الصلاحية.');
        RateLimiter::clear($key);
        return $otp;
    }

    private function checkPassword(Request $r,?User $user)
    {
        $password=$r->validate(['password'=>'required|string|max:72'])['password'];
        $key='pwd:'.hash('sha256',$this->phone($r));
        abort_if(RateLimiter::tooManyAttempts($key,5),429);
        RateLimiter::hit($key,300);
        abort_unless($user && !$user->needs_password && Hash::check($password,$user->password),422,'تحقق من رقم الهاتف وكلمة المرور.');
        RateLimiter::clear($key);
    }

    public function signIn(Request $r)
    {
        $phone=$this->phone($r);
        $u=User::wherePhone($phone)->first();
        $this->checkPassword($r,$u);
        abort_if($u->disabled_at,422,'الحساب معطّل. اختر إعادة التفعيل.');
        if ($u->two_factor || !$u->phone_verified_at) return $this->send($phone,null,'login',$u->id);
        return self::issue($u,$r);
    }

    public static function issue(User $user,Request $r)
    {
        $name=mb_substr($r->userAgent()?:'Waraq',0,100);
        $token=$user->createToken($name,['*'],now()->addHours(12))->plainTextToken;
        return ['token'=>$token,'user'=>$user];
    }

    public function verifyOtp(Request $request)
    {
        $phone=$this->phone($request);
        $purpose=$request->validate(['purpose'=>'sometimes|required|in:login,reset,reactivate'])['purpose']??'login';
        if ($purpose==='reset') $request->validate(['password'=>'required|string|confirmed|min:8|max:72']);
        $user=User::wherePhone($phone)->first();
        $otp=$this->consume($request,$phone,$purpose,$user?->id);
        return DB::transaction(function () use ($request,$phone,$purpose,$user,$otp) {
            $user=$user?User::lockForUpdate()->findOrFail($user->id):new User(['phone'=>$phone]);
            abort_unless($user->phone===$phone,422);
            abort_if($user->disabled_at && $purpose!=='reactivate',422);
            if (!$user->exists) {
                abort_unless($purpose==='login',422);
                abort_unless($otp->reader_email && $otp->reader_password,422,'اختر إنشاء حساب وأدخل بياناتك أولاً.');
                $user->pending_email=$otp->reader_email;
                $user->role=FirstOwner::claim($phone) ? 'owner' : 'borrower';
                $user->name=$otp->reader_name;
                $user->needs_password=false;
                $user->password=$otp->reader_password;
            }
            if ($request->boolean('consent')) $user->consented_at=now();
            if ($purpose==='reactivate') $user->disabled_at=null;
            if ($purpose==='reset') {
                $user->password=$request->input('password');
                $user->needs_password=false;
                $user->tokens()->delete();
            }
            $user->phone_verified_at=now();
            $user->save();
            if ($purpose==='reset' && $user->two_factor) return ['reset'=>true];
            return self::issue($user,$request);
        },3);
    }

    public function changePassword(Request $request)
    {
        $user = $request->user();
        $data = $request->validate([
            'current_password' => [$user->needs_password ? 'nullable' : 'required', 'string', 'max:255'],
            'password' => ['required', 'string', 'confirmed', 'min:8', 'max:72', 'different:current_password'],
        ]);
        if (!$user->needs_password && !Hash::check($data['current_password'], $user->password)) {
            return response()->json(['message' => 'كلمة المرور الحالية غير صحيحة.'], 422);
        }
        DB::table('otps')->where('account_id',$user->id)->delete();
        $user->password = $data['password'];
        $user->needs_password = false;
        $user->save();
        $user->tokens()->where('id', '!=', $user->currentAccessToken()->getKey())->delete();
        return response()->json(['message' => 'تم حفظ كلمة المرور.']);
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()->delete();
        return response()->json(['message' => 'تم تسجيل الخروج.']);
    }
}

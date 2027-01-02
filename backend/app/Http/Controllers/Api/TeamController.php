<?php

namespace App\Http\Controllers\Api;

use App\Models\Book;
use App\Models\Order;
use App\Models\User;
use App\Services\LibraryAgent;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class TeamController
{
    // Staff retain their personal reader identity. Grants belong to one library only.
    public const RIGHTS=['stock','orders','dispatch','returns','insights'];

    public function index(Request $r)
    {
        $owner=$r->user()->role==='owner';
        $rows=DB::table('library_staff as s')
            ->join('users as u','u.id','=',$owner?'s.user_id':'s.owner_id')
            ->where($owner?'s.owner_id':'s.user_id',$r->user()->id)->whereNull('u.disabled_at')
            ->get(['s.id','u.id as account','u.name','s.permissions']);
        return ['members'=>$rows->map(function($row){
            $row->permissions=json_decode($row->permissions,true);
            return $row;
        })];
    }

    public function grant(Request $r)
    {
        abort_unless($r->user()->role==='owner',403);
        $data=$r->validate(['account'=>'required|integer','permissions'=>'required|array|min:1|max:5',
            'permissions.*'=>['string','distinct',Rule::in(self::RIGHTS)]]);
        $rights=array_values($data['permissions']);
        if (array_intersect(['dispatch','returns'],$rights) && !in_array('orders',$rights,true)) $rights[]='orders';
        $user=User::whereKey($data['account'])->whereRole('borrower')->whereNull('disabled_at')->first();
        abort_unless($user && ($user->phone_verified_at || config('app.showcase')),422,'استخدم رقم حساب قارئ موثّق.');
        DB::table('library_staff')->upsert([['user_id'=>$user->id,'owner_id'=>$r->user()->id,
            'permissions'=>json_encode($rights),'created_at'=>now(),'updated_at'=>now()]],
            ['owner_id','user_id'],['permissions','updated_at']);
        return $this->index($r);
    }

    public function revoke(Request $r,int $id)
    {
        abort_unless($r->user()->role==='owner',403);
        abort_unless(DB::table('library_staff')->where('owner_id',$r->user()->id)->where('id',$id)->delete(),404);
        return ['removed'=>true];
    }

    private function rights(Request $r,int $owner): array
    {
        $actor=$r->user();
        abort_if($actor->disabled_at,403);
        if ($actor->role==='owner' && $actor->id===$owner) return self::RIGHTS;
        abort_unless($actor->role==='borrower' && User::whereKey($owner)->whereRole('owner')->whereNull('disabled_at')->exists(),403);
        $record=DB::table('library_staff')->where('owner_id',$owner)->where('user_id',$actor->id)->lockForUpdate()->first();
        abort_unless($record,403);
        return json_decode($record->permissions,true);
    }

    public function work(Request $r,int $owner,string $section)
    {
        abort_unless(in_array($section,$this->rights($r,$owner),true),403);
        if ($section==='stock') return ['books'=>Book::whereOwnerId($owner)->orderBy('quantity')->get(['id','title','quantity'])];
        abort_unless($section==='orders',403);
        return ['orders'=>Order::whereHas('items.book',fn($q)=>$q->whereOwnerId($owner))
            ->whereDoesntHave('items.book',fn($q)=>$q->where('owner_id','!=',$owner))
            ->where('borrower_id','!=',$r->user()->id)
            ->whereHas('items',fn($q)=>$q->whereNull('returned_at'))->latest('id')
            ->with(['items:id,book_id,order_id,book_title,quantity,returned_at,return_date','items.book:id,title'])
            ->get(['id','status'])];
    }

    public function process(Request $r,int $owner,Order $order,OrderController $controller)
    {
        abort_if($order->borrower_id===$r->user()->id,403);
        $data=$r->validate(['action'=>'required|in:preparing,sent,return','item'=>'required_if:action,return|integer']);
        return DB::transaction(function () use($r,$owner,$order,$controller,$data){
            $return=$data['action']==='return';
            $rights=$this->rights($r,$owner);
            abort_unless(in_array($return?'returns':'dispatch',$rights,true) && in_array('orders',$rights,true),403);
            // Internal attribute only. Never read this from input or change the authenticated user.
            $r->attributes->set('staffLibrary',$owner);
            if ($return) $controller->receiveReturn($r,$order,$data['item']);
            else {
                $r->replace(['status'=>$data['action']]);
                $controller->updateStatus($r,$order);
            }
            return ['saved'=>true];
        },3);
    }

    public function assist(Request $r,LibraryAgent $agent)
    {
        $data=$r->validate(['owner'=>'required|integer','question'=>'required|string|max:240','lang'=>'sometimes|in:ar,en']);
        $owner=(int)$data['owner'];
        $rights=$this->rights($r,$owner);
        return $agent->answer($owner,$rights,$data['question'],($data['lang']??'ar')==='en');
    }
}

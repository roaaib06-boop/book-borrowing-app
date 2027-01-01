<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Book;
use App\Models\User;
use App\Services\Circulation;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class CommunityController extends Controller
{
    public function holds(Request $r)
    {
        Circulation::expire();
        $u=$r->user();
        $rows=DB::table('holds as h')->join('books as b','b.id','=','h.book_id')
            ->join('users as u','u.id','=','h.user_id')->orderBy('h.id')
            ->where($u->role==='owner'?'b.owner_id':'h.user_id',$u->id);
        return ['holds'=>$rows->get(['h.*','b.title','u.name'])];
    }

    // One entry per book and reader. Switching from wait to reserve cannot skip a queue.
    public function hold(Request $r,Book $book)
    {
        $u=$r->user();
        abort_unless($u->role==='borrower',403);
        $kind=$r->validate(['kind'=>'required|in:reserved,waiting,watch'])['kind'];
        return DB::transaction(function () use ($book,$u,$kind) {
            $book=Book::lockForUpdate()->findOrFail($book->id);
            Circulation::release($book);
            $keys=['book_id'=>$book->id,'user_id'=>$u->id];
            $row=DB::table('holds')->where($keys)->first();
            if ($row?->kind===$kind) return ['hold'=>$row];
            abort_if($row!==null,409,'ألغِ الحجز الحالي أولاً.');
            $free=Circulation::available($book)>0;
            abort_if(($kind==='reserved')!==$free,409,'تغيّر التوفر. حدّث قائمة الكتب.');
            DB::table('holds')->insert($keys+['kind'=>$kind,'created_at'=>now(),'updated_at'=>now(),
                'expires_at'=>$kind==='reserved'?now()->addDay():null]);
            if ($kind!=='watch') Circulation::notice($book->owner_id,$kind,$book->title);
            return ['hold'=>DB::table('holds')->where($keys)->first()];
        },3);
    }

    public function cancel(Request $r,int $id)
    {
        return DB::transaction(function () use ($r,$id) {
            $row=DB::table('holds')->find($id);
            abort_unless($row,404);
            $book=Book::lockForUpdate()->findOrFail($row->book_id);
            $u=$r->user();
            abort_unless($u->id===$row->user_id || ($u->role==='owner' && $u->id===$book->owner_id),403);
            if (DB::table('holds')->delete($id) && $u->id!==$row->user_id)
                Circulation::notice($row->user_id,'released',$book->title);
            Circulation::release($book);
            return ['removed'=>true];
        },3);
    }

    // Materialize due dates on inbox refresh, also usable on a laptop without cron.
    public function notices(Request $r)
    {
        $u=$r->user();
        Circulation::expire();
        if ($u->preferences['notifications']??true) {
            $rows=DB::table('order_items as i')->join('orders as o','o.id','=','i.order_id')
                ->join('books as b','b.id','=','i.book_id')
                ->where($u->role==='owner'?'b.owner_id':'o.borrower_id',$u->id)
                ->whereIn('o.status',['received','sent'])->whereNull('i.returned_at')
                ->where('i.return_date','<=',today()->addDays(3)->toDateString())
                ->get(['i.id','i.order_id','i.return_date','b.title']);
            foreach ($rows as $item) {
                $event=$item->return_date<today()->toDateString()?'late':'due';
                Circulation::notice($u->id,$event,"#$item->order_id · $item->title · $item->return_date",
                    "$event:$item->id:$item->return_date");
            }
        }
        $q=DB::table('notices')->where('user_id',$u->id);
        $page=max(1,(int)$r->input('page',1));
        return ['unread'=>(clone $q)->whereNull('read_at')->count(),'total'=>(clone $q)->count(),
            'notices'=>$q->latest('id')->forPage($page,40)->get()];
    }

    public function seen(Request $r)
    {
        $id=$r->validate(['id'=>'sometimes|required|integer'])['id']??null;
        $q=DB::table('notices')->where('user_id',$r->user()->id);
        if ($id!==null) abort_unless($q->where('id',$id)->exists(),404);
        return ['changed'=>$q->whereNull('read_at')->update(['read_at'=>now()])];
    }

    public function entries(Request $r)
    {
        $u=$r->user();
        $rows=DB::table('reading_entries')->where('user_id',$u->id)->orderByDesc('viewed_at')->get();
        $popular=DB::table('order_items as i')->join('orders as o','o.id','=','i.order_id')
            ->join('books as b','b.id','=','i.book_id')
            ->when($u->role==='owner',fn($q)=>$q->where('b.owner_id',$u->id))
            ->whereIn('o.status',['sent','received'])->selectRaw('b.id, SUM(i.quantity) as copies')
            ->groupBy('b.id')->orderByDesc('copies')->limit(10)->get();
        $likes=DB::table('favorites')->where('user_id',$u->id)->pluck('book_id')
            ->merge($rows->filter(fn($row)=>$row->rating>=4 || $row->shelf)->pluck('book_id'))
            ->merge(DB::table('order_items as i')->join('orders as o','i.order_id','=','o.id')
                ->where('o.borrower_id',$u->id)->pluck('book_id'))->unique();
        $genres=Book::whereIn('id',$likes)->pluck('category_id');
        $suggestions=Book::whereIn('category_id',$genres)->whereNotIn('id',$likes)
            ->where('quantity','>',0)->latest('id')->limit(12)->pluck('id');
        $reviews=DB::table('reading_entries')->where('shared',true)->whereNotNull('review')
            ->latest('updated_at')->limit(50)->get(['book_id','rating','review']);
        return ['entries'=>$rows,'popular'=>$popular,'suggestions'=>$suggestions,'reviews'=>$reviews];
    }

    public function entry(Request $r,Book $book)
    {
        $d=$r->validate(['shelf'=>'nullable|string|max:60','progress'=>'sometimes|required|integer|between:0,100',
            'note'=>'nullable|string|max:2000','rating'=>'nullable|integer|between:1,5','review'=>'nullable|string|max:800',
            'shared'=>'sometimes|required|boolean','viewed'=>'sometimes|boolean']);
        $keys=['user_id'=>$r->user()->id,'book_id'=>$book->id];
        return DB::transaction(function () use ($keys,$d) {
            $q=DB::table('reading_entries')->where($keys);
            $old=$q->lockForUpdate()->first();
            if (($d['viewed']??false) && (request()->user()->preferences['history']??true)) $d['viewed_at']=now();
            unset($d['viewed']);
            if (array_key_exists('progress',$d))
                $d['finished_at']=((int)$d['progress']===100)?($old?->finished_at??now()):null;
            if (!$old) $d['created_at']=now();
            DB::table('reading_entries')->updateOrInsert($keys,$d+['updated_at'=>now()]);
            return ['entry'=>$q->first()];
        },3);
    }

    public function forget(Request $r,Book $book)
    {
        DB::table('reading_entries')->where(['user_id'=>$r->user()->id,'book_id'=>$book->id])->delete();
        return ['removed'=>true];
    }

    public function messages(Request $r)
    {
        $u=$r->user();
        $rows=DB::table('library_messages')->where($u->role==='owner'?'owner_id':'user_id',$u->id)
            ->latest('id')->limit(100)->get();
        $libraries=User::whereRole('owner')->whereNull('disabled_at')->get(['id','name']);
        return ['libraries'=>$libraries,'messages'=>$rows];
    }

    public function ask(Request $r)
    {
        abort_unless($r->user()->role==='borrower',403);
        $d=$r->validate(['owner_id'=>'required|integer','book_id'=>'nullable|integer',
            'type'=>'required|in:add,report,help,suggestion,rating','body'=>'required|string|max:1500',
            'rating'=>'required_if:type,rating|nullable|integer|between:1,5']);
        abort_unless(User::whereRole('owner')->whereNull('disabled_at')->whereKey($d['owner_id'])->exists(),422);
        if (isset($d['book_id'])) abort_unless(Book::whereKey($d['book_id'])->where('owner_id',$d['owner_id'])->exists(),422);
        $id=DB::table('library_messages')->insertGetId($d+['user_id'=>$r->user()->id,'created_at'=>now(),'updated_at'=>now()]);
        Circulation::notice($d['owner_id'],'message',"#$id");
        return ['id'=>$id];
    }

    public function reply(Request $r,int $id)
    {
        $u=$r->user();
        $q=DB::table('library_messages')->where('id',$id);
        $row=$q->first();
        abort_unless($u->role==='owner' && $row?->owner_id===$u->id,403);
        $q->update($r->validate(['reply'=>'required|string|max:1500'])+['updated_at'=>now()]);
        Circulation::notice($row->user_id,'reply',"#$id");
        return ['saved'=>true];
    }
}

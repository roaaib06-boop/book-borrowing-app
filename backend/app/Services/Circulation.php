<?php

namespace App\Services;

use App\Models\Book;
use App\Models\User;
use Illuminate\Support\Facades\DB;

class Circulation
{
    public static function notice(int $user, string $event, string $detail, ?string $dedup=null): void
    {
        if ((User::find($user)?->preferences['notifications'] ?? true) === false) return;
        $row = ['user_id'=>$user, 'event'=>$event, 'detail'=>mb_substr($detail,0,250),
            'dedup'=>$dedup ? "$user:$dedup" : null, 'created_at'=>now(), 'updated_at'=>now()];
        DB::table('notices')->insertOrIgnore($row);
    }

    // Stock on the shelf changes on shipment. Pending commitments reduce only free copies.
    private static function totals(array $ids, ?int $except): array
    {
        $committed=DB::table('order_items as i')->join('orders as o','i.order_id','=','o.id')
            ->whereIn('i.book_id',$ids)->whereIn('o.status',['pending','preparing'])->where('o.inventory_deducted',false)
            ->groupBy('i.book_id')->selectRaw('i.book_id, SUM(i.quantity) AS total')->pluck('total','i.book_id');
        $held=DB::table('holds')->whereIn('book_id',$ids)->where('kind','reserved')->where('expires_at','>',now())
            ->when($except,fn($q)=>$q->where('user_id','!=',$except))->groupBy('book_id')
            ->selectRaw('book_id, COUNT(*) AS total')->pluck('total','book_id');
        $counts=[];
        foreach ($ids as $id) $counts[$id]=(int)($committed[$id]??0)+(int)($held[$id]??0);
        return $counts;
    }

    public static function available(Book $book, ?int $reader=null): int
    {
        return max(0,$book->quantity-self::totals([$book->id],$reader)[$book->id]);
    }

    public static function catalog($books, ?int $reader=null)
    {
        $totals=self::totals($books->pluck('id')->all(),$reader);
        foreach ($books as $book) $book->quantity=max(0,$book->quantity-$totals[$book->id]);
        return $books;
    }

    // Called with the book locked. Waiters gain one 24h reservation in arrival order.
    public static function release(Book $book): void
    {
        $rows=DB::table('holds')->where('book_id',$book->id);
        (clone $rows)->where('kind','reserved')->where('expires_at','<=',now())->delete();
        $available=self::available($book);
        if (!$available) return;
        $waiting=(clone $rows)->where('kind','waiting')->orderBy('id')->limit($available)->get();
        foreach ($waiting as $row) {
            DB::table('holds')->where('id',$row->id)->update(['kind'=>'reserved','expires_at'=>now()->addDay(),'updated_at'=>now()]);
            self::notice($row->user_id,'reserved',$book->title);
            $available--;
        }
        if ($available) {
            foreach ((clone $rows)->where('kind','watch')->get() as $row) {
                self::notice($row->user_id,'available',$book->title);
                DB::table('holds')->where('id',$row->id)->delete();
            }
        }
    }

    public static function expire(): void
    {
        $ids=DB::table('holds')->where('expires_at','<=',now())->distinct()->pluck('book_id');
        foreach ($ids as $id) DB::transaction(function () use ($id) {
            if ($book=Book::lockForUpdate()->find($id)) self::release($book);
        },3);
    }
}

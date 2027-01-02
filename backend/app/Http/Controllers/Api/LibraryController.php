<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Book;
use App\Services\Circulation;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class LibraryController extends Controller
{
    public function favorites(Request $request)
    {
        $ids = DB::table('favorites')->where('user_id', $request->user()->id)->pluck('book_id');
        $books=Book::with(['category','owner:id,name'])->whereIn('id',$ids)->orderBy('title')->get();
        return response()->json(['books'=>Circulation::catalog($books,$request->user()->id)]);
    }

    public function save(Request $request, Book $book)
    {
        DB::table('favorites')->insertOrIgnore(['user_id' => $request->user()->id, 'book_id' => $book->id]);
        return response()->json(['saved' => true]);
    }

    public function remove(Request $request, Book $book)
    {
        DB::table('favorites')->where('user_id', $request->user()->id)->where('book_id', $book->id)->delete();
        return response()->json(['saved' => false]);
    }

    // Limit rows before counting, including orders shared by several libraries.
    private function entries(Request $request)
    {
        $user = $request->user();
        $query = DB::table('orders as o')->join('order_items as i', 'i.order_id', '=', 'o.id')
            ->join('books as b', 'b.id', '=', 'i.book_id');
        return $user->role === 'owner'
            ? $query->where('b.owner_id', $user->id)
            : $query->where('o.borrower_id', $user->id);
    }

    public function report(Request $request)
    {
        $dates = $request->validate([
            'from' => ['required', 'date_format:Y-m-d'],
            'to' => ['required', 'date_format:Y-m-d', 'after_or_equal:from'],
        ]);
        $rows = $this->entries($request)->where('o.created_at', '>=', $dates['from'])
            ->where('o.created_at', '<', CarbonImmutable::parse($dates['to'])->addDay());
        $overdue=(clone $rows)->whereIn('o.status',['sent','received'])->whereNull('i.returned_at')
            ->where('i.return_date','<',today()->toDateString())->orderBy('i.return_date')
            ->get(['o.id','b.title','i.return_date'])->each(function($i){
                $i->days=(int) CarbonImmutable::parse($i->return_date)->startOfDay()->diffInDays(today());
            });
        $books = (clone $rows)->whereIn('o.status', ['sent', 'received'])
            ->groupBy('b.id', 'b.title')->selectRaw('b.id, b.title, SUM(i.quantity) as copies')
            ->orderByDesc('copies')->get();
        $orders = $rows->groupBy('o.status')->selectRaw('o.status, COUNT(DISTINCT o.id) as total')->get();
        return response()->json(['books' => $books, 'orders' => $orders,'overdue'=>$overdue]);
    }

    public function alerts(Request $request)
    {
        $rows = $this->entries($request);
        if ($request->user()->role === 'owner') {
            $alerts = $rows->where('o.status', 'pending')->distinct()->orderByDesc('o.id')->get(['o.id']);
        } else {
            $today = CarbonImmutable::today();
            $alerts = $rows->whereIn('o.status', ['sent', 'received'])->whereNull('i.returned_at')->orderBy('i.return_date')
                ->get(['o.id', 'b.title', 'i.return_date', 'i.id as item_id'])
                ->map(function ($item) use ($today) {
                    $item->days = (int) $today->diffInDays(CarbonImmutable::parse($item->return_date));
                    return $item;
                });
        }
        return response()->json(['alerts' => $alerts]);
    }
}

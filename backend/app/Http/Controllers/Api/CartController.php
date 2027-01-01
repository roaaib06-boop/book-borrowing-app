<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Book;
use App\Services\Circulation;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class CartController extends Controller
{
    // [CART] Only the current borrower's items are returned or changed.
    public function index(Request $request)
    {
        $items = DB::table('cart_items')->where('user_id', $request->user()->id)
            ->orderByDesc('created_at')->get(['book_id', 'quantity', 'return_date']);
        $books = Book::with(['category', 'owner:id,name'])->whereIn('id', $items->pluck('book_id'))->get()->keyBy('id');
        Circulation::catalog($books,$request->user()->id);
        return response()->json(['items' => $items->map(function ($item) use ($books) {
            $item->book = $books->get($item->book_id);
            return $item;
        })->filter(fn ($row) => $row->book)->values()]);
    }

    public function put(Request $request, Book $book)
    {
        abort_unless($request->user()->role === 'borrower', 403);
        $data = $request->validate([
            'quantity' => ['required', 'integer', 'min:1', 'max:'.Circulation::available($book,$request->user()->id)],
            'return_date' => ['required', 'date_format:Y-m-d', 'after_or_equal:today'],
        ]);
        DB::table('cart_items')->upsert([[
            'user_id' => $request->user()->id, 'book_id' => $book->id,
            'quantity' => $data['quantity'], 'return_date' => $data['return_date'],
            'created_at' => now(), 'updated_at' => now(),
        ]], ['user_id', 'book_id'], ['quantity', 'return_date', 'updated_at']);
        return response()->json(['saved' => true]);
    }

    public function remove(Request $request, int $book)
    {
        DB::table('cart_items')->where('user_id', $request->user()->id)->where('book_id', $book)->delete();
        return response()->json(['saved' => false]);
    }
}

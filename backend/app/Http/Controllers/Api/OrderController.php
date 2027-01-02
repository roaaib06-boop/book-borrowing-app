<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Book;
use App\Services\Circulation;
use App\Models\Order;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class OrderController extends Controller
{
    // [ORDERS] Scope list results to the borrower or the library's books.
    public function index(Request $request)
    {
        $user = $request->user();

        if ($user->role === 'owner') {
            $orders = Order::with(['borrower:id,name,phone', 'items.book.category'])
                ->whereDoesntHave('items.book', fn($q)=>$q->where('owner_id','!=',$user->id))
                ->whereHas('items.book', function ($q) use ($user) {
                    $q->where('owner_id', $user->id);
                })
                ->latest('id')
                ->get();
        } else {
            $orders = Order::with(['items.book.category', 'items.book.owner:id,name'])
                ->where('borrower_id', $user->id)
                ->latest('id')
                ->get();
        }

        return response()->json([
            'orders' => $orders,
        ]);
    }

    // [CART] Ship and charge each library independently, in one atomic checkout.
    public function store(Request $request)
    {
        abort_unless($request->user()->role === 'borrower', 403);
        $data = $request->validate([
            'delivery_address' => ['required', 'string', 'max:500'],
            'payment_info' => ['required', 'string', 'in:cash'],
            'from_cart' => ['sometimes', 'boolean'],
            'items' => ['required', 'array', 'min:1', 'max:100'],
            'items.*.book_id' => ['required', 'integer', 'distinct', 'exists:books,id'],
            'items.*.quantity' => ['sometimes', 'integer', 'min:1'],
            'items.*.unit_price' => ['sometimes', 'numeric', 'min:0'],
            'items.*.return_date' => ['required', 'date_format:Y-m-d', 'after_or_equal:today'],
        ]);

        $orders = DB::transaction(function () use ($request, $data) {
            $reader = $request->user()->id;
            $items = collect($data['items'])->keyBy(fn($item)=>(int)$item['book_id']);
            abort_if($items->count() !== count($data['items']),422);
            $books = Book::whereIn('id', $items->keys())->orderBy('id')->lockForUpdate()->get();
            abort_unless($books->count() === $items->count(), 422, 'تغيّرت الكتب المتوفرة. حدّث السلة.');
            $fromCart = $data['from_cart'] ?? false;
            if ($fromCart) {
                $cart = DB::table('cart_items')->where('user_id', $reader)->whereIn('book_id', $items->keys());
                $lines = (clone $cart)->orderBy('book_id')->lockForUpdate()->get()->keyBy('book_id');
            }

            $orders = [];
            foreach ($books->groupBy('owner_id') as $group) {
                $order = Order::create([
                    'borrower_id' => $reader, 'delivery_address' => $data['delivery_address'],
                    'payment_info' => $data['payment_info'], 'status' => 'pending', 'payment_status' => 'unpaid',
                ]);
                foreach ($group as $book) {
                    $item = $items[$book->id];
                    $qty = (int) ($item['quantity'] ?? 1);
                    Circulation::release($book);
                    abort_if($qty > Circulation::available($book, $reader), 422, "الكمية غير كافية لكتاب {$book->title}.");
                    if ($fromCart) {
                        $line = $lines->get($book->id);
                        abort_if(!$line || $line->quantity != $qty || $line->return_date !== $item['return_date']
                            || !isset($item['unit_price']) || (float) $item['unit_price'] !== (float) $book->price,
                            409, 'تغيّرت السلة أو الأسعار. حدّث السلة وراجع الطلب.');
                    }
                    DB::table('holds')->where('book_id',$book->id)->where('user_id',$reader)->delete();
                    $order->items()->create([
                        'book_title'=>$book->title, 'book_id' => $book->id, 'quantity' => $qty,
                        'unit_price' => $book->price, 'return_date' => $item['return_date'],
                    ]);
                }
                Circulation::notice($group->first()->owner_id,'order','#'.$order->id);
                $orders[] = $order->load('items.book.category');
            }
            if ($fromCart) {
                abort_unless($cart->delete() === $items->count(), 409, 'تغيّرت السلة.');
            }
            return $orders;
        });

        return response()->json(['message' => 'تم إنشاء الطلب', 'order' => $orders[0],
            'order_ids' => array_column($orders, 'id')], 201);
    }

    // [POLICY] Only the owner of every line may manage the order, including older records.
    private function owned(Request $request, Order $order): Order
    {
        $owner=$request->user();
        $library=$request->attributes->get('staffLibrary');
        if (!$library) {
            abort_unless($owner->role==='owner',403);
            $library=$owner->id;
        }
        $locked=Order::with('items.book')->lockForUpdate()->findOrFail($order->id);
        abort_unless($locked->items->isNotEmpty() &&
            $locked->items->every(fn($line)=>$line->book?->owner_id === $library),403);
        return $locked;
    }

    public function show(Request $request, Order $order)
    {
        $user=$request->user();
        if ($user->role==='owner') {
            $order=DB::transaction(fn()=>$this->owned($request,$order));
        } else {
            abort_unless($order->borrower_id===$user->id,403);
        }
        return ['order'=>$order->load('items.book.category')];
    }

    public function update(Request $request, Order $order)
    {
        return DB::transaction(function () use ($request,$order) {
            $order=$this->owned($request,$order);
            abort_unless(in_array($order->status,['pending','preparing'],true),422);
            $data=$request->validate(['delivery_address'=>'required|string|max:500','items'=>'prohibited',
                'status'=>'prohibited','payment_status'=>'prohibited']);
            $order->delivery_address=$data['delivery_address'];
            $order->save();
            Circulation::notice($order->borrower_id,'address','#'.$order->id);
            return ['order'=>$order];
        },3);
    }

    public function destroy(Request $request, Order $order)
    {
        return DB::transaction(function () use ($request,$order) {
            $order=$this->owned($request,$order);
            abort_unless(in_array($order->status,['pending','preparing'],true) && $order->payment_status==='unpaid',422);
            $order->delete();
            foreach ($order->items->sortBy('book_id') as $line) {
                $book=Book::lockForUpdate()->findOrFail($line->book_id);
                if ($order->inventory_deducted) $book->increment('quantity',$line->quantity);
                Circulation::release($book);
            }
            Circulation::notice($order->borrower_id,'cancelled','#'.$order->id);
            return ['removed'=>true];
        },3);
    }

    // [STOCK] Debit once when leaving the library, never on a retry.
    public function updateStatus(Request $request, Order $order)
    {
        return DB::transaction(function () use ($request,$order) {
            $order=$this->owned($request,$order);
            $next=$request->validate(['status'=>'required|in:pending,preparing,sent,received'])['status'];
            if ($order->status===$next) return ['order'=>$order];
            $transitions=['pending'=>'preparing','preparing'=>'sent','sent'=>'received'];
            abort_unless(($transitions[$order->status]??null)===$next,422,'انتقال حالة الطلب غير مسموح');
            if ($next==='sent' && !$order->inventory_deducted) {
                foreach ($order->items->sortBy('book_id') as $line) {
                    $book=Book::lockForUpdate()->findOrFail($line->book_id);
                    abort_if($book->quantity<$line->quantity,422,'الكمية غير متاحة.');
                    $book->decrement('quantity',$line->quantity);
                    if ($book->quantity<=2) Circulation::notice($book->owner_id,'low',$book->title);
                }
                $order->inventory_deducted=true;
            }
            if ($next==='sent') $order->sent_at=now();
            if ($next==='received') $order->received_at=now();
            $order->status=$next;
            $order->save();
            Circulation::notice($order->borrower_id,$next,'#'.$order->id);
            return ['order'=>$order->fresh('items.book')];
        },3);
    }

    public function confirmReceipt(Request $request, Order $order)
    {
        abort_unless($request->user()->role==='borrower',403);
        abort_if(count($request->all()),422);
        return DB::transaction(function () use ($request,$order) {
            $order=Order::with('items.book')->lockForUpdate()->findOrFail($order->id);
            abort_unless($order->borrower_id===$request->user()->id,403);
            abort_unless($order->status==='sent' && $order->inventory_deducted,409,'تأكيد الاستلام متاح بعد الإرسال فقط.');
            $order->status='received';
            $order->received_at=now();
            $order->save();
            foreach ($order->items->pluck('book.owner_id')->filter()->unique() as $id)
                Circulation::notice($id,'received','#'.$order->id);
            Circulation::notice($order->borrower_id,'received','#'.$order->id);
            return ['order'=>$order];
        },3);
    }

    // [PAYMENT]
    public function updatePaymentStatus(Request $request, Order $order)
    {
        return DB::transaction(function () use ($request,$order) {
            $order=$this->owned($request,$order);
            $payment=$request->validate(['payment_status'=>'required|in:paid,unpaid'])['payment_status'];
            if ($order->payment_status!==$payment) {
                $order->update(['payment_status'=>$payment]);
                Circulation::notice($order->borrower_id,$payment,'#'.$order->id);
            }
            return ['order'=>$order];
        },3);
    }

    // [RETURNS] A return belongs to one order line, independently of other books.
    public function receiveReturn(Request $request, Order $order, int $item)
    {
        return DB::transaction(function () use ($request,$order,$item) {
            $order=$this->owned($request,$order);
            abort_unless($order->status==='received' && $order->inventory_deducted,422);
            $line=$order->items()->lockForUpdate()->findOrFail($item);
            if (!$line->returned_at) {
                $book=Book::lockForUpdate()->findOrFail($line->book_id);
                $line->returned_at=now();
                $line->extension_requested=null;
                $line->save();
                $book->increment('quantity',$line->quantity);
                Circulation::notice($order->borrower_id,'returned',$book->title);
                Circulation::release($book);
            }
            return ['item'=>$line];
        },3);
    }

    public function extension(Request $request, Order $order, int $item)
    {
        return DB::transaction(function () use ($request,$order,$item) {
            $reader=$request->user()->role==='borrower';
            if ($reader) {
                abort_unless($order->borrower_id===$request->user()->id,403);
                $order=Order::lockForUpdate()->findOrFail($order->id);
            } else $order=$this->owned($request,$order);
            $line=$order->items()->lockForUpdate()->findOrFail($item);
            abort_if($line->returned_at || $order->status!=='received',422);
            if ($reader) {
                abort_if($request->has('approve'),403);
                abort_if($line->extension_requested,409);
                $data=$request->validate(['requested_date'=>['required','date_format:Y-m-d','after:today','after:'.$line->return_date]]);
                $line->extension_requested=$data['requested_date'];
                Circulation::notice($line->book->owner_id,'extension','#'.$order->id);
            } else {
                abort_unless($line->extension_requested,422);
                $approve=$request->validate(['approve'=>'required|boolean'])['approve'];
                if ($approve) {
                    abort_if($line->extension_requested<=today()->toDateString(),422);
                    $line->return_date=$line->extension_requested;
                }
                $line->extension_requested=null;
                Circulation::notice($order->borrower_id,$approve?'extended':'declined','#'.$order->id);
            }
            $line->save();
            return ['item'=>$line];
        },3);
    }
}

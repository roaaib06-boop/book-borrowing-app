<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Book;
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
                ->whereHas('items.book', function ($q) use ($user) {
                    $q->where('owner_id', $user->id);
                })
                ->latest()
                ->get();
        } else {
            $orders = Order::with(['items.book.category', 'items.book.owner:id,name,phone'])
                ->where('borrower_id', $user->id)
                ->latest()
                ->get();
        }

        return response()->json([
            'orders' => $orders,
        ]);
    }

    // [ORDERS] Save delivery, payment information, and a return date for each item.
    public function store(Request $request)
    {
        $data = $request->validate([
            'delivery_address' => ['required', 'string', 'max:500'],
            'payment_info' => ['required', 'string', 'max:500'],
            'items'               => ['required', 'array', 'min:1'],
            'items.*.book_id'     => ['required', 'distinct', 'exists:books,id'],
            'items.*.quantity'    => ['nullable', 'integer', 'min:1'],
            'items.*.return_date' => ['required', 'date', 'after_or_equal:today'],
        ]);

        try {
            $order = DB::transaction(function () use ($request, $data) {
                $order = Order::create([
                    'borrower_id'    => $request->user()->id,
                    'delivery_address' => $data['delivery_address'],
                    'payment_info' => $data['payment_info'],
                    'status'         => 'pending',
                    'payment_status' => 'unpaid',
                ]);

                foreach ($data['items'] as $item) {
                    $qty = $item['quantity'] ?? 1;
                    $book = Book::lockForUpdate()->findOrFail($item['book_id']);

                    if ($book->quantity < $qty) {
                        throw new \RuntimeException("الكمية المطلوبة غير متوفرة للكتاب: {$book->title}");
                    }

                    $order->items()->create([
                        'book_id'     => $book->id,
                        'quantity'    => $qty,
                        'return_date' => $item['return_date'],
                    ]);

                }

                return $order->load(['items.book.category']);
            });

            return response()->json([
                'message' => 'تم إنشاء طلب الاستعارة',
                'order'   => $order,
            ], 201);
        } catch (\RuntimeException $e) {
            return response()->json([
                'message' => $e->getMessage(),
            ], 422);
        }
    }

    public function update(Request $request, Order $order)
    {
        if ($order->borrower_id !== $request->user()->id) {
            return response()->json([
                'message' => 'غير مصرح لك بتعديل هذا الطلب',
            ], 403);
        }

        if (! in_array($order->status, ['pending', 'preparing'])) {
            return response()->json([
                'message' => 'لا يمكن تعديل طلب تم إرساله أو استلامه',
            ], 422);
        }

        $data = $request->validate([
            'delivery_address' => ['sometimes', 'string', 'max:500'],
            'payment_info' => ['sometimes', 'string', 'max:500'],
            'items'               => ['required', 'array', 'min:1'],
            'items.*.book_id'     => ['required', 'distinct', 'exists:books,id'],
            'items.*.quantity'    => ['nullable', 'integer', 'min:1'],
            'items.*.return_date' => ['required', 'date', 'after_or_equal:today'],
        ]);

        try {
            $updatedOrder = DB::transaction(function () use ($order, $data) {
                // إعادة الكميات القديمة للمخزون وحذف العناصر القديمة
                $order = Order::with('items')->lockForUpdate()->findOrFail($order->id);
                abort_unless(in_array($order->status, ['pending', 'preparing'], true), 422);
                if ($order->inventory_deducted) {
                    foreach ($order->items->sortBy('book_id') as $oldItem) {
                        Book::lockForUpdate()->findOrFail($oldItem->book_id)->increment('quantity', $oldItem->quantity);
                    }
                }
                $order->update([
                    'delivery_address' => $data['delivery_address'] ?? $order->delivery_address,
                    'payment_info' => $data['payment_info'] ?? $order->payment_info,
                    'inventory_deducted' => false,
                ]);
                $order->items()->delete();

                // إضافة العناصر الجديدة وخصم كمياتها
                foreach ($data['items'] as $item) {
                    $qty = $item['quantity'] ?? 1;
                    $book = Book::lockForUpdate()->findOrFail($item['book_id']);

                    if ($book->quantity < $qty) {
                        throw new \RuntimeException("الكمية المطلوبة غير متوفرة للكتاب: {$book->title}");
                    }

                    $order->items()->create([
                        'book_id'     => $book->id,
                        'quantity'    => $qty,
                        'return_date' => $item['return_date'],
                    ]);

                }

                return $order->fresh(['items.book.category']);
            });

            return response()->json([
                'message' => 'تم تعديل الطلب وتحديث الكميات بنجاح',
                'order'   => $updatedOrder,
            ]);
        } catch (\RuntimeException $e) {
            return response()->json([
                'message' => $e->getMessage(),
            ], 422);
        }
    }

    public function destroy(Request $request, Order $order)
    {
        $user = $request->user();
        $isBorrower = $order->borrower_id === $user->id;
        $isOwner = $order->items()->whereHas('book', fn ($q) => $q->where('owner_id', $user->id))->exists();

        if (! $isBorrower && ! $isOwner) {
            return response()->json([
                'message' => 'غير مصرح لك بحذف هذا الطلب',
            ], 403);
        }

        DB::transaction(function () use ($order) {
            $order = Order::with('items')->lockForUpdate()->findOrFail($order->id);
            if ($order->inventory_deducted && $order->status !== 'received') {
                foreach ($order->items as $item) {
                    $item->book()->increment('quantity', $item->quantity);
                }
            }
            $order->delete();
        });

        return response()->json([
            'message' => 'تم حذف الطلب وإعادة الكميات بنجاح',
        ]);
    }

    // [RECEIPT] Only the borrower who placed the shipped order can confirm receipt.
    public function updateStatus(Request $request, Order $order)
    {
        $user = $request->user();
        $next = $request->validate(['status' => ['required', 'in:pending,preparing,sent,received']])['status'];

        $updated = DB::transaction(function () use ($order, $user, $next) {
            $locked = Order::with('items')->lockForUpdate()->findOrFail($order->id);
            if ($next === 'received') {
                abort_unless($user->role === 'borrower' && $locked->borrower_id === $user->id, 403);
            } else {
                abort_unless($user->role === 'owner' && $this->ownsBooksIn($locked, $user->id), 403);
            }

            if ($locked->status === $next) return $locked->load('items.book');

            $allowed = $next === 'received'
                ? $locked->status === 'sent'
                : in_array($locked->status, ['pending', 'preparing'], true);
            abort_unless($allowed, 422, 'انتقال حالة الطلب غير مسموح');

            // [STOCK] Debit inventory once, inside the same transaction as shipping.
            if ($next === 'sent' && !$locked->inventory_deducted) {
                foreach ($locked->items->sortBy('book_id') as $item) {
                    $book = Book::lockForUpdate()->findOrFail($item->book_id);
                    abort_if($book->quantity < $item->quantity, 422, "الكمية غير كافية لشحن الكتاب: {$book->title}");
                    $book->decrement('quantity', $item->quantity);
                }
                $locked->inventory_deducted = true;
            }

            $locked->status = $next;
            $locked->save();

            return $locked->load('items.book');
        });

        return response()->json(['message' => 'تم تحديث حالة الطلب بنجاح', 'order' => $updated]);
    }

    private function ownsBooksIn(Order $order, int $userId): bool
    {
        return $order->items()->whereHas('book', fn ($query) => $query->where('owner_id', $userId))->exists();
    }


    // [PAYMENT] Only a library that owns books in the order may update payment.
    public function updatePaymentStatus(Request $request, Order $order)
    {
        if ($request->user()->role !== 'owner' || !$this->ownsBooksIn($order, $request->user()->id)) {
            return response()->json([
                'message' => 'فقط صاحب المكتبة يمكنه تحديث حالة الدفع',
            ], 403);
        }

        $data = $request->validate([
            'payment_status' => ['required', 'in:unpaid,paid'],
        ]);

        $order->update([
            'payment_status' => $data['payment_status'],
        ]);

        return response()->json([
            'message' => 'تم تحديث حالة الدفع بنجاح',
            'order'   => $order->fresh(),
        ]);
    }
}
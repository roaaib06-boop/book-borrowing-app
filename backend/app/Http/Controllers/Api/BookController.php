<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Book;
use Illuminate\Http\Request;

class BookController extends Controller
{
    // [WEB] Include out-of-stock titles only in the signed-in owner's inventory.
    public function inventory(Request $request)
    {
        abort_unless($request->user()->role === 'owner', 403);
        return response()->json(['books' => $request->user()->books()->with('category')->latest('id')->get()]);
    }

    // [BOOKS] Filter to available books, then apply search and category options.
    public function index(Request $request)
    {
        $query = Book::with(['category', 'owner:id,name,role'])
            ->where('quantity', '>', 0);

        if ($request->filled('category_id')) {
            $query->where('category_id', $request->category_id);
        }

        if ($request->filled('category')) {
            $query->whereHas('category', function ($q) use ($request) {
                $q->where('name', 'like', '%' . $request->category . '%');
            });
        }

        if ($request->filled('owner_id')) {
            $query->where('owner_id', $request->owner_id);
        }

        if ($request->filled('search')) {
            $search = $request->search;
            $query->where(function ($q) use ($search) {
                $q->where('title', 'like', '%' . $search . '%')
                  ->orWhere('author', 'like', '%' . $search . '%');
            });
        }

        return response()->json([
            'books' => $query->latest()->get(),
        ]);
    }

    public function show(Book $book)
    {
        $book->load(['category', 'owner:id,name,role']);

        return response()->json([
            'book' => $book,
        ]);
    }

    // [BOOKS] Require the library owner role and a valid category ID.
    public function store(Request $request)
    {
        if ($request->user()->role !== 'owner') {
            return response()->json([
                'message' => 'غير مصرح لك بإضافة كتب، هذه الصلاحية مخصصة لصاحب المكتبة فقط',
            ], 403);
        }

        $data = $request->validate([
            'category_id' => ['required', 'exists:categories,id'],
            'title'       => ['required', 'string', 'max:255'],
            'author'      => ['required', 'string', 'max:255'],
            'quantity'    => ['required', 'integer', 'min:0'],
            'price'       => ['required', 'numeric', 'min:0', 'max:99999999.99', 'decimal:0,2'],
            'description' => ['nullable', 'string'],
        ]);

        $book = Book::create([
            'owner_id'    => $request->user()->id,
            'category_id' => $data['category_id'],
            'title'       => $data['title'],
            'author'      => $data['author'],
            'quantity'    => $data['quantity'],
            'price'       => $data['price'],
            'description' => $data['description'] ?? null,
        ]);

        $book->load(['category', 'owner:id,name,role']);

        return response()->json([
            'message' => 'تم إضافة الكتاب بنجاح',
            'book'    => $book,
        ], 201);
    }

    public function update(Request $request, Book $book)
    {
        if ($request->user()->role !== 'owner' || $book->owner_id !== $request->user()->id) {
            return response()->json([
                'message' => 'غير مصرح لك بتعديل هذا الكتاب',
            ], 403);
        }

        $data = $request->validate([
            'category_id' => ['sometimes', 'exists:categories,id'],
            'title'       => ['sometimes', 'string', 'max:255'],
            'author'      => ['sometimes', 'string', 'max:255'],
            'quantity'    => ['sometimes', 'integer', 'min:0'],
            'price'       => ['sometimes', 'numeric', 'min:0', 'max:99999999.99', 'decimal:0,2'],
            'description' => ['nullable', 'string'],
        ]);

        $book->update($data);

        return response()->json([
            'message' => 'تم تعديل الكتاب بنجاح',
            'book'    => $book->fresh(['category', 'owner:id,name,role']),
        ]);
    }

    public function destroy(Request $request, Book $book)
    {
        if ($request->user()->role !== 'owner' || $book->owner_id !== $request->user()->id) {
            return response()->json([
                'message' => 'غير مصرح لك بحذف هذا الكتاب',
            ], 403);
        }

        abort_if(\App\Models\OrderItem::where('book_id', $book->id)->exists(),
            409, 'هذا الكتاب مرتبط بطلبات. حدّد الكمية بصفر لإخفائه من الفهرس.');
        $book->delete();

        return response()->json([
            'message' => 'تم حذف الكتاب بنجاح',
        ]);
    }
}

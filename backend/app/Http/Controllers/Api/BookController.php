<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Book;
use App\Services\CatalogSearch;
use App\Services\Circulation;
use Illuminate\Support\Facades\DB;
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
        $filter=$request->validate(['min_price'=>'nullable|numeric|min:0','max_price'=>'nullable|numeric|min:0',
            'search'=>'nullable|string|max:150','category'=>'nullable|string|max:100','per_page'=>'nullable|integer|between:1,100',
            'page'=>'nullable|integer|min:1','availability'=>'nullable|in:available,all,out']);
        Circulation::expire();
        $reader=$request->user('sanctum')?->id;
        $query=Book::with(['category','owner:id,name,role']);
        foreach (['category_id','owner_id','isbn'] as $key) {
            if ($request->filled($key)) $query->where($key,$request->input($key));
        }
        if ($request->filled('min_price')) $query->where('price','>=',$filter['min_price']);
        if ($request->filled('max_price')) $query->where('price','<=',$filter['max_price']);
        $list=Circulation::catalog($query->latest('id')->get(),$reader);
        $availability=$filter['availability']??'available';
        $list=$list->filter(fn($b)=>($availability==='all'||($availability==='out'?$b->quantity<=0:$b->quantity>0))
            && CatalogSearch::matches($b,$filter['category']??'',true)
            && CatalogSearch::matches($b,$filter['search']??''))->values();
        $total=$list->count();
        if (isset($filter['per_page'])) $list=$list->forPage($filter['page']??1,$filter['per_page'])->values();
        return ['books'=>$list,'total'=>$total];
    }

    public function show(Request $request, Book $book)
    {
        $book->load(['category','owner:id,name,role']);
        $book->quantity=Circulation::available($book,$request->user('sanctum')?->id);
        return ['book'=>$book];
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
            'description' => ['nullable', 'string','max:5000'],
            'isbn' => ['nullable','regex:/^(?:[0-9]{9}[0-9X]|[0-9]{13})$/'],
        ]);

        $this->categoryAllowed($data['category_id'],$request->user()->id);
        $book = Book::create([
            'isbn'=>$data['isbn']??null,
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
            'description' => ['nullable', 'string','max:5000'],
            'isbn' => ['nullable','regex:/^(?:[0-9]{9}[0-9X]|[0-9]{13})$/'],
        ]);

        if (isset($data['category_id'])) $this->categoryAllowed($data['category_id'],$request->user()->id);
        $book=DB::transaction(function () use ($data,$book) {
            $locked=Book::lockForUpdate()->findOrFail($book->id);
            if (isset($data['quantity'])) {
                abort_if($data['quantity']<$locked->quantity-Circulation::available($locked),409,'الكمية أقل من عدد النسخ المحجوزة.');
            }
            $locked->update($data);
            Circulation::release($locked);
            return $locked;
        },3);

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
        abort_if(DB::table('holds')->where('book_id',$book->id)->exists(),409);
        $book->delete();

        return response()->json([
            'message' => 'تم حذف الكتاب بنجاح',
        ]);
    }
    private function categoryAllowed($category,$owner): void
    {
        abort_unless(DB::table('categories')->where('id',$category)
            ->where(fn($q)=>$q->whereNull('owner_id')->orWhere('owner_id',$owner))->exists(),403);
    }
}

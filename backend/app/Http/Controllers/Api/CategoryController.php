<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Category;
use Illuminate\Http\Request;

class CategoryController extends Controller
{
    public function index(Request $request)
    {
        return response()->json([
            'categories' => Category::when($request->user('sanctum')?->role==='owner',
                fn($q)=>$q->where(fn($c)=>$c->whereNull('owner_id')->orWhere('owner_id',$request->user('sanctum')->id)))
                ->orderBy('name')->get(),
        ]);
    }

    public function store(Request $request)
    {
        abort_unless($request->user()->role === 'owner', 403);
        $data = $request->validate([
            'name' => ['required', 'string', 'max:100', 'unique:categories,name'],
            'description_ar'=>'nullable|string|max:600','description_en'=>'nullable|string|max:600',
            'name_en'=>'nullable|string|max:100','name_ar'=>'nullable|string|max:100',
        ]);

        $category = Category::create($data+['owner_id'=>$request->user()->id]);

        return response()->json([
            'message'  => 'تم إضافة التصنيف بنجاح',
            'category' => $category,
        ], 201);
    }
    public function update(Request $request, Category $category)
    {
        abort_unless($request->user()->role==='owner' && $category->owner_id===$request->user()->id,403);
        $category->update($request->validate(['description_ar'=>'nullable|string|max:600','description_en'=>'nullable|string|max:600',
            'name_ar'=>'required|string|max:100','name_en'=>'required|string|max:100']));
        return ['category'=>$category];
    }

    public function destroy(Request $request, Category $category)
    {
        abort_unless($request->user()->role==='owner' && $category->owner_id===$request->user()->id,403);
        abort_if($category->books()->exists(),409);
        $category->delete();
        return ['removed'=>true];
    }
}

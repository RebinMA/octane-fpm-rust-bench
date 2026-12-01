<?php

namespace App\Http\Controllers;

use App\Http\Requests\IndexProductRequest;
use App\Http\Requests\StoreProductRequest;
use App\Models\Product;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Http\JsonResponse;

class ProductController extends Controller
{
    /**
     * List the first 20 products in a category.
     *
     * @return Collection<int, Product>
     */
    public function index(IndexProductRequest $request): Collection
    {
        return Product::where('category', $request->validated('category'))
            ->orderBy('id')
            ->limit(20)
            ->get();
    }

    /**
     * Store a new product.
     */
    public function store(StoreProductRequest $request): JsonResponse
    {
        $product = Product::create($request->validated());

        return response()->json($product, 201);
    }
}

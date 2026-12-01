<?php

use App\Models\Product;
use Database\Seeders\ProductSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Testing\Fluent\AssertableJson;

uses(RefreshDatabase::class);

const PRODUCT_KEYS = ['id', 'name', 'sku', 'price', 'stock', 'category', 'description', 'created_at', 'updated_at'];

const ISO_8601 = '/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?Z$/';

/**
 * Assert a single serialized product has exactly the contract keys and types.
 *
 * @param  array<string, mixed>  $product
 */
function assertProductShape(array $product): void
{
    expect(array_keys($product))->toEqualCanonicalizing(PRODUCT_KEYS)
        ->and($product['id'])->toBeInt()
        ->and($product['name'])->toBeString()
        ->and($product['sku'])->toBeString()
        ->and($product['price'])->toBeString()->toMatch('/^\d+\.\d{2}$/')
        ->and($product['stock'])->toBeInt()
        ->and($product['category'])->toBeIn(Product::CATEGORIES)
        ->and(is_null($product['description']) || is_string($product['description']))->toBeTrue()
        ->and($product['created_at'])->toMatch(ISO_8601)
        ->and($product['updated_at'])->toMatch(ISO_8601);
}

describe('GET /api/products', function () {
    beforeEach(fn () => $this->seed(ProductSeeder::class));

    it('returns the first 20 products of a category ordered by id', function () {
        $response = $this->getJson('/api/products?category=books')->assertOk();

        $products = $response->json();

        expect($products)->toHaveCount(20);

        $expectedIds = Product::where('category', 'books')->orderBy('id')->limit(20)->pluck('id')->all();
        expect(array_column($products, 'id'))->toBe($expectedIds);

        foreach ($products as $product) {
            expect($product['category'])->toBe('books');
            assertProductShape($product);
        }
    });

    it('rejects a missing category', function () {
        $this->getJson('/api/products')
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['category']);
    });

    it('rejects an unknown category', function () {
        $this->getJson('/api/products?category=weapons')
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['category']);
    });

    it('returns 422 json even without an Accept header', function () {
        $this->get('/api/products?category=nope')
            ->assertUnprocessable()
            ->assertJson(fn (AssertableJson $json) => $json->has('message')->has('errors.category'));
    });
});

describe('POST /api/products', function () {
    $payload = [
        'name' => 'Bench Product',
        'sku' => 'BENCH-001',
        'price' => '49.99',
        'stock' => 10,
        'category' => 'books',
        'description' => 'Created by the load test.',
    ];

    it('creates a product and returns 201 with the full key set', function () use ($payload) {
        $response = $this->postJson('/api/products', $payload)->assertCreated();

        $product = $response->json();
        assertProductShape($product);

        expect($product)
            ->name->toBe('Bench Product')
            ->sku->toBe('BENCH-001')
            ->price->toBe('49.99')
            ->stock->toBe(10)
            ->category->toBe('books')
            ->description->toBe('Created by the load test.');

        $this->assertDatabaseHas('products', ['id' => $product['id'], 'sku' => 'BENCH-001', 'price' => '49.99']);
    });

    it('allows the same sku to be posted twice', function () use ($payload) {
        $this->postJson('/api/products', $payload)->assertCreated();
        $this->postJson('/api/products', $payload)->assertCreated();

        expect(Product::where('sku', 'BENCH-001')->count())->toBe(2);
    });

    it('returns the full key set when description is omitted', function () use ($payload) {
        unset($payload['description']);

        $product = $this->postJson('/api/products', $payload)->assertCreated()->json();

        assertProductShape($product);
        expect($product['description'])->toBeNull();
    });

    it('returns the standard 422 json on invalid input', function () {
        $this->postJson('/api/products', [
            'name' => str_repeat('a', 256),
            'sku' => str_repeat('b', 65),
            'price' => -1,
            'stock' => 1.5,
            'category' => 'weapons',
            'description' => str_repeat('c', 2001),
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['name', 'sku', 'price', 'stock', 'category', 'description'])
            ->assertJsonStructure(['message', 'errors']);

        expect(Product::count())->toBe(0);
    });

    it('requires all mandatory fields', function () {
        $this->postJson('/api/products', [])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['name', 'sku', 'price', 'stock', 'category'])
            ->assertJsonMissingValidationErrors(['description']);
    });
});

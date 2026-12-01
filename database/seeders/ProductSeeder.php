<?php

namespace Database\Seeders;

use App\Models\Product;
use Illuminate\Database\Seeder;

class ProductSeeder extends Seeder
{
    /**
     * Number of products to seed.
     */
    public const COUNT = 10_000;

    /**
     * Fixed timestamp so the seeded rows are byte-identical on every run.
     */
    public const SEEDED_AT = '2025-01-01 00:00:00';

    /**
     * Seed 10,000 deterministic products (fixed Faker seed + fixed timestamps).
     */
    public function run(): void
    {
        fake()->seed(42);

        $rows = [];

        for ($i = 0; $i < self::COUNT; $i++) {
            $rows[] = [
                'name' => ucfirst(fake()->words(3, true)),
                'sku' => strtoupper(fake()->bothify('???-#####')),
                'price' => number_format(fake()->randomFloat(2, 1, 999), 2, '.', ''),
                'stock' => fake()->numberBetween(0, 1000),
                'category' => fake()->randomElement(Product::CATEGORIES),
                'description' => fake()->optional(0.8)->paragraph(),
                'created_at' => self::SEEDED_AT,
                'updated_at' => self::SEEDED_AT,
            ];
        }

        foreach (array_chunk($rows, 1000) as $chunk) {
            Product::insert($chunk);
        }
    }
}

<?php

it('returns the hello message', function () {
    $this->getJson('/api/hello')
        ->assertOk()
        ->assertExactJson(['message' => 'Hello, world!']);
});

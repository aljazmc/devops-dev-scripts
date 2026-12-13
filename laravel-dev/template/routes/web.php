<?php

use App\Http\Controllers\GuestbookController;
use Illuminate\Support\Facades\Route;

Route::get('/', [GuestbookController::class, 'index'])->name('guestbook');
Route::post('/', [GuestbookController::class, 'store'])->middleware('throttle:60,1');

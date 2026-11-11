-- 0001_extensions_enums.sql
create extension if not exists pgcrypto;

create type public.user_role as enum ('patient', 'pharmacist');

-- Dart StockStatus: inStock -> 'in_stock', low -> 'low', out -> 'out'
create type public.stock_status as enum ('in_stock', 'low', 'out');

-- Dart StockUpdateSource: pharmacist -> 'pharmacist', pos -> 'pos'
create type public.stock_update_source as enum ('pharmacist', 'pos');

-- Dart StockDisputeReason: notThere -> 'not_there',
-- wrongItem -> 'wrong_item', closed -> 'closed'
create type public.dispute_reason as enum ('not_there', 'wrong_item', 'closed');

-- Dart BarcodeLinkSource: user -> 'user', pharmacy -> 'pharmacy'
create type public.barcode_link_source as enum ('user', 'pharmacy');

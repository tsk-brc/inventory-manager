class DashboardController < ApplicationController
  LIST_LIMIT = 10
  DAILY_COUNT_DAYS = 7

  def index
    @out_of_stock_count = Product.out_of_stock.count
    @out_of_stock_products = Product.out_of_stock.ordered.limit(LIST_LIMIT)
    @low_stock_products = low_stock_products
    @warehouses = Warehouse.with_stock_summary.ordered
    @daily_counts = StockMovement.daily_counts(days: DAILY_COUNT_DAYS)
    @recent_movements = StockMovement.recent.includes(:product, :warehouse, :user).limit(LIST_LIMIT)
  end

  private

  # 在庫がない商品は別に警告するので、ここには含めない
  def low_stock_products
    Product.low_stock.in_stock.ordered.preload(:inventories).limit(LIST_LIMIT)
  end
end

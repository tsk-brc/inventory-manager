# db:prepareは、DBを新しく作ったときにseedも流す。本番に、パスワードが公開されている管理者を作らない
return if Rails.env.production?

admin, tokyo_staff, osaka_staff = %w[
  admin@example.com
  tokyo-staff@example.com
  osaka-staff@example.com
].map { |email| User.find_or_create_by!(email: email) { |u| u.password = 'password' } }
admin.update!(admin: true)

# 商品・在庫・入出庫の一覧でページ送りを試せるよう、それぞれ1ページの件数より多く用意する
products = [
  { name: 'Wireless Mouse', sku: 'ELEC-0001', description: 'Ergonomic wireless mouse', minimum_quantity: 20 },
  { name: 'USB-C Cable', sku: 'ELEC-0002', description: '1m USB-C to USB-C cable', minimum_quantity: 50 },
  { name: 'Mechanical Keyboard', sku: 'ELEC-0003', description: 'Cherry MX Blue switches', minimum_quantity: 10 },
  { name: 'Webcam', sku: 'ELEC-0004', description: '1080p webcam with microphone', minimum_quantity: 10 },
  { name: 'USB Hub', sku: 'ELEC-0005', description: '4-port USB 3.0 hub', minimum_quantity: 15 },
  { name: 'Noise Cancelling Headset', sku: 'ELEC-0006', description: 'Over-ear call headset', minimum_quantity: 8 },
  { name: 'Monitor Stand', sku: 'FURN-0001', description: 'Adjustable monitor arm', minimum_quantity: 5 },
  { name: 'Desk Lamp', sku: 'FURN-0002', description: 'LED desk lamp with dimmer', minimum_quantity: 15 },
  { name: 'Office Chair', sku: 'FURN-0003', description: 'Mesh chair with lumbar support', minimum_quantity: 5 },
  { name: 'Standing Desk', sku: 'FURN-0004', description: 'Electric height-adjustable desk', minimum_quantity: 3 },
  { name: 'Filing Cabinet', sku: 'FURN-0005', description: '3-drawer lockable cabinet', minimum_quantity: 4 },
  { name: 'Ballpoint Pen (10 pack)', sku: 'STAT-0001', description: 'Black, 0.7mm', minimum_quantity: 40 },
  { name: 'A4 Copy Paper', sku: 'STAT-0002', description: '500 sheets, 80gsm', minimum_quantity: 100 },
  { name: 'Sticky Notes', sku: 'STAT-0003', description: '76x76mm, assorted colors', minimum_quantity: 30 },
  { name: 'Whiteboard Marker Set', sku: 'STAT-0004', description: '4 colors, chisel tip', minimum_quantity: 20 },
  { name: 'Shipping Box (M)', sku: 'PACK-0001', description: '350x250x200mm corrugated box', minimum_quantity: 200 },
  { name: 'Packing Tape', sku: 'PACK-0002', description: '48mm x 50m, clear', minimum_quantity: 60 },
  { name: 'Bubble Wrap Roll', sku: 'PACK-0003', description: '600mm x 42m', minimum_quantity: 10 },
  { name: 'Shipping Label Roll', sku: 'PACK-0004', description: '100x150mm, 500 labels', minimum_quantity: 25 },
  { name: 'Safety Gloves', sku: 'SAFE-0001', description: 'Cut-resistant, size L', minimum_quantity: 30 },
  { name: 'Safety Helmet', sku: 'SAFE-0002', description: 'Adjustable, white', minimum_quantity: 10 },
  { name: 'High-Visibility Vest', sku: 'SAFE-0003', description: 'Reflective, one size', minimum_quantity: 15 },
  { name: 'All-Purpose Cleaner', sku: 'CLEN-0001', description: '750ml spray bottle', minimum_quantity: 20 },
  { name: 'Microfiber Cloth (5 pack)', sku: 'CLEN-0002', description: '300x300mm', minimum_quantity: 25 },
  { name: 'Trash Bags (50 pack)', sku: 'CLEN-0003', description: '45L, clear', minimum_quantity: 30 },
  { name: 'Coffee Beans', sku: 'FOOD-0001', description: '1kg, medium roast', minimum_quantity: 12 },
  { name: 'Green Tea Bags', sku: 'FOOD-0002', description: '100 bags', minimum_quantity: 15 },
  { name: 'Mineral Water (24 pack)', sku: 'FOOD-0003', description: '500ml bottles', minimum_quantity: 20 }
].map { |attrs| Product.find_or_create_by!(sku: attrs[:sku]) { |p| p.assign_attributes(attrs) } }

tokyo, osaka = [
  { name: 'Tokyo Main', address: '1-1-1 Marunouchi, Chiyoda-ku, Tokyo' },
  { name: 'Osaka Branch', address: '2-3-4 Umeda, Kita-ku, Osaka' }
].map { |attrs| Warehouse.find_or_create_by!(name: attrs[:name]) { |w| w.assign_attributes(attrs) } }

# キーは何日前の入出庫か。在庫が足りなくならないよう、古い順に並べる。
# CIではテスト用のDBにもこのデータが入る。在庫不足の商品をダッシュボードの表示件数まで増やすと、
# specで作った商品が一覧から押し出されて失敗する
movements_by_days_ago = {
  60 => [
    ['ELEC-0001', tokyo, :inbound, 100, 'Initial stock', admin],
    ['ELEC-0002', tokyo, :inbound, 200, 'Initial stock', admin],
    ['ELEC-0003', tokyo, :inbound, 30, 'Initial stock', admin],
    ['FURN-0001', osaka, :inbound, 15, 'Initial stock', admin],
    ['FURN-0002', osaka, :inbound, 40, 'Initial stock', admin]
  ],
  52 => [
    ['ELEC-0004', tokyo, :inbound, 35, 'Initial stock', tokyo_staff],
    ['ELEC-0005', tokyo, :inbound, 60, 'Initial stock', tokyo_staff],
    ['ELEC-0006', tokyo, :inbound, 25, 'Initial stock', tokyo_staff],
    ['STAT-0001', tokyo, :inbound, 150, 'Initial stock', tokyo_staff],
    ['STAT-0002', tokyo, :inbound, 400, 'Initial stock', tokyo_staff]
  ],
  45 => [
    ['FURN-0003', osaka, :inbound, 20, 'Initial stock', osaka_staff],
    ['FURN-0004', osaka, :inbound, 12, 'Initial stock', osaka_staff],
    ['FURN-0005', osaka, :inbound, 10, 'Initial stock', osaka_staff],
    ['PACK-0001', osaka, :inbound, 600, 'Initial stock', osaka_staff],
    ['PACK-0002', osaka, :inbound, 180, 'Initial stock', osaka_staff]
  ],
  38 => [
    ['ELEC-0001', tokyo, :outbound, 85, 'Bulk order', admin],
    ['STAT-0003', tokyo, :inbound, 90, 'Initial stock', tokyo_staff],
    ['STAT-0004', tokyo, :inbound, 45, 'Initial stock', tokyo_staff],
    ['PACK-0003', osaka, :inbound, 30, 'Initial stock', osaka_staff]
  ],
  30 => [
    ['ELEC-0002', tokyo, :outbound, 160, 'Monthly shipment', admin],
    ['PACK-0004', osaka, :inbound, 70, 'Initial stock', osaka_staff],
    ['SAFE-0001', osaka, :inbound, 80, 'Initial stock', osaka_staff],
    ['SAFE-0002', osaka, :inbound, 24, 'Initial stock', osaka_staff]
  ],
  21 => [
    ['FURN-0002', osaka, :outbound, 30, 'Store transfer', admin],
    ['CLEN-0001', tokyo, :inbound, 55, 'Initial stock', tokyo_staff],
    ['CLEN-0002', tokyo, :inbound, 60, 'Initial stock', tokyo_staff],
    ['CLEN-0003', tokyo, :inbound, 75, 'Initial stock', tokyo_staff]
  ],
  14 => [
    ['FOOD-0001', tokyo, :inbound, 20, 'Initial stock', tokyo_staff],
    ['FOOD-0001', osaka, :inbound, 10, 'Initial stock', osaka_staff],
    ['FOOD-0002', osaka, :inbound, 40, 'Initial stock', osaka_staff]
  ],
  9 => [
    ['PACK-0001', osaka, :outbound, 250, 'Monthly shipment', osaka_staff],
    ['STAT-0002', tokyo, :outbound, 120, 'Office supply request', tokyo_staff]
  ],
  # 在庫がちょうどゼロになる
  5 => [
    ['PACK-0003', osaka, :outbound, 30, 'Bulk order', osaka_staff]
  ],
  # 2つの倉庫の合計が、ちょうどminimum_quantityになる
  2 => [
    ['FOOD-0001', tokyo, :outbound, 13, 'Office supply request', tokyo_staff],
    ['FOOD-0001', osaka, :outbound, 5, 'Office supply request', osaka_staff]
  ],
  1 => [
    ['ELEC-0005', tokyo, :outbound, 20, 'Store transfer', admin]
  ]
}

# 入出庫がすでにある商品に重ねて記録すると、手元で変えた在庫数が崩れる
new_products = products.reject { |product| product.stock_movements.exists? }.index_by(&:sku)

ActiveRecord::Base.transaction do
  movements_by_days_ago.each do |days_ago, movements|
    movements.each_with_index do |(sku, warehouse, operation_type, quantity, reason, user), index|
      product = new_products[sku]
      next unless product

      service = StockMovementService.new(
        params: {
          product_id: product.id, warehouse_id: warehouse.id, operation_type: operation_type,
          quantity: quantity, reason: reason,
          created_at: days_ago.days.ago.change(hour: 9 + index, min: 15)
        },
        user: user
      )
      raise "#{sku}: #{service.error}" unless service.call
    end
  end
end

Rails.logger.debug do
  "Seed data loaded: #{Product.count} products, #{Warehouse.count} warehouses, #{StockMovement.count} movements"
end

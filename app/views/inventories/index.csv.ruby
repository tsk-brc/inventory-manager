csv_table(
  [
    Product.human_attribute_name(:name),
    Product.human_attribute_name(:sku),
    Warehouse.human_attribute_name(:name),
    Inventory.human_attribute_name(:quantity),
    t('.status')
  ],
  @inventories.map do |inventory|
    [
      inventory.product.name,
      inventory.product.sku,
      inventory.warehouse.name,
      inventory.quantity,
      stock_status_label(low_stock: inventory.quantity <= inventory.product.minimum_quantity)
    ]
  end
)

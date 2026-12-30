csv_table(
  [
    Product.human_attribute_name(:sku),
    Product.human_attribute_name(:name),
    Product.human_attribute_name(:minimum_quantity),
    Product.human_attribute_name(:total_quantity),
    t('.status')
  ],
  @products.map do |product|
    [
      product.sku,
      product.name,
      product.minimum_quantity,
      product.total_quantity,
      stock_status_label(low_stock: product.low_stock?)
    ]
  end
)

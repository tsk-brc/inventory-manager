csv_table(
  [
    StockMovement.human_attribute_name(:created_at),
    StockMovement.human_attribute_name(:operation_type),
    StockMovement.human_attribute_name(:product),
    StockMovement.human_attribute_name(:warehouse),
    StockMovement.human_attribute_name(:quantity),
    StockMovement.human_attribute_name(:user)
  ],
  @stock_movements.map do |movement|
    [
      movement.created_at.strftime('%Y-%m-%d %H:%M'),
      operation_type_label(movement.operation_type),
      movement.product.name,
      movement.warehouse.name,
      movement.quantity,
      movement.user.email
    ]
  end
)

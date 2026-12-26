module ApplicationHelper
  def operation_type_label(operation_type)
    StockMovement.human_attribute_name("operation_type.#{operation_type}")
  end
end

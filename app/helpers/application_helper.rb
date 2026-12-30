module ApplicationHelper
  def operation_type_label(operation_type)
    StockMovement.human_attribute_name("operation_type.#{operation_type}")
  end

  def operation_type_badge(operation_type)
    tag.span(operation_type_label(operation_type), class: "badge badge-#{operation_type}")
  end

  def stock_status_label(low_stock:)
    low_stock ? t('shared.status.low_stock') : t('shared.status.ok')
  end

  def stock_status_badge(low_stock:)
    tag.span(stock_status_label(low_stock:), class: "badge #{low_stock ? 'badge-low-stock' : 'badge-ok'}")
  end

  def field_class(form, attribute, base = 'form-control')
    class_names(base, 'is-invalid': form.object.errors.include?(attribute))
  end

  def field_errors(form, attribute)
    # errors[attribute]だと「を入力してください」のように、項目名のない文になる
    messages = form.object.errors.full_messages_for(attribute)
    return if messages.empty?

    tag.div(safe_join(messages, tag.br), class: 'invalid-feedback')
  end
end

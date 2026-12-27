module FieldErrorHelpers
  # Bootstrapは、is-invalidの要素より後ろに並んだ兄弟のinvalid-feedbackだけを表示する
  def field_error(field_id)
    response.parsed_body.at_css("##{field_id}.is-invalid ~ .invalid-feedback")&.text
  end

  def invalid_field_ids
    response.parsed_body.css('.is-invalid').pluck('id')
  end
end

RSpec.configure do |config|
  config.include FieldErrorHelpers, type: :request
end

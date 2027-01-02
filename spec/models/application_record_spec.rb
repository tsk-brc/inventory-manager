require 'rails_helper'

# 翻訳がない属性名は、エラーにならず英語のまま表示される
RSpec.describe ApplicationRecord do
  {
    Product => %w[total_quantity stock_movements inventories],
    Warehouse => %w[stock_movements inventories],
    Inventory => %w[product warehouse],
    StockMovement => %w[product warehouse user created_at operation_type.inbound operation_type.outbound],
    User => %w[password password_confirmation current_password remember_me stock_movements created_at]
  }.each do |model, extra_names|
    it "has Japanese names for #{model} and its attributes" do
      columns = model == User ? %w[email admin] : model.column_names - %w[id created_at updated_at sku user_id]

      untranslated = (columns + extra_names).reject { |name| model.human_attribute_name(name).match?(/[ぁ-んァ-ヶ一-龠]/) }
      expect(untranslated).to be_empty
      expect(model.model_name.human).to match(/[ぁ-んァ-ヶ一-龠]/)
    end
  end
end

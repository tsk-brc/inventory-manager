class StockMovement < ApplicationRecord
  belongs_to :product
  belongs_to :warehouse
  belongs_to :user

  enum :operation_type, { inbound: 0, outbound: 1 }

  validates :quantity, numericality: { only_integer: true, greater_than: 0 }
  validates :operation_type, presence: true

  scope :recent, -> { order(created_at: :desc, id: :desc) }
  scope :with_operation_type, ->(type) { where(operation_type: type) if type.present? }
  scope :for_product, ->(id) { where(product_id: id) if id.present? }
  scope :in_warehouse, ->(id) { where(warehouse_id: id) if id.present? }
  scope :recorded_from, ->(date) { where(created_at: date.beginning_of_day..) if date }
  scope :recorded_until, ->(date) { where(created_at: ...date.next_day.beginning_of_day) if date }
end

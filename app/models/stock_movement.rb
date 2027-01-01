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

  def self.daily_counts(days:)
    dates = Array.new(days) { |n| Date.current - n }
    counts = recorded_from(dates.last).recorded_until(dates.first).count_by_date_and_type

    dates.index_with do |date|
      operation_types.keys.index_with { |type| counts.fetch([date, type], 0) }
    end
  end

  # DBの日時はUTCなので、SQLのDATE関数で集計すると日本時間の0時で区切れない
  def self.count_by_date_and_type
    pluck(:created_at, :operation_type).map { |created_at, type| [created_at.to_date, type] }.tally
  end
end

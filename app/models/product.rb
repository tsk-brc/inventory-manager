class Product < ApplicationRecord
  has_many :inventories, dependent: :destroy
  has_many :warehouses, through: :inventories
  has_many :stock_movements, dependent: :restrict_with_error

  validates :name, presence: true
  validates :sku, presence: true, uniqueness: true
  validates :minimum_quantity, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :ordered, -> { order(:name, :id) }
  scope :search, lambda { |keyword|
    where('products.name ILIKE :q OR products.sku ILIKE :q', q: contains_pattern(keyword)) if keyword.present?
  }
  scope :in_stock, -> { where(id: Inventory.where(quantity: 1..).select(:product_id)) }
  # 一度も入庫していない商品には在庫の行がないので、「在庫数が0の行がある」では判定できない
  scope :out_of_stock, -> { where.not(id: Inventory.where(quantity: 1..).select(:product_id)) }

  def total_quantity
    # 読み込み済みでも、関連へのsum(:quantity)は毎回SQLを発行する
    inventories.loaded? ? inventories.sum(&:quantity) : inventories.sum(:quantity)
  end

  def low_stock?
    total_quantity <= minimum_quantity
  end

  def self.low_stock
    left_joins(:inventories)
      .group(:id)
      .having('COALESCE(SUM(inventories.quantity), 0) <= products.minimum_quantity')
  end
end

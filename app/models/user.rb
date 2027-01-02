class User < ApplicationRecord
  devise :database_authenticatable, :recoverable, :rememberable, :validatable, :lockable

  has_many :stock_movements, dependent: :restrict_with_error
end

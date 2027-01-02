require 'rails_helper'

RSpec.describe 'db:seed', type: :task do
  before { Rails.application.load_seed }

  it 'makes only one of the sample users an admin' do
    sample_users = User.where(email: %w[admin@example.com tokyo-staff@example.com osaka-staff@example.com])
    expect(sample_users.where(admin: true).pluck(:email)).to eq(['admin@example.com'])
  end

  it 'adds nothing in production, where the published password would be a way in' do
    StockMovement.delete_all
    User.delete_all
    allow(Rails).to receive(:env).and_return(ActiveSupport::EnvironmentInquirer.new('production'))

    expect { Rails.application.load_seed }.not_to change(User, :count).from(0)
  end

  it 'fills more than one page of products, inventories and stock movements' do
    [Product, Inventory, StockMovement].each do |model|
      expect(model.page(1).total_pages).to be > 1, "#{model} fits on one page"
    end
  end

  it 'includes a product that is out of stock and one exactly at its minimum quantity' do
    expect(Product.find_by!(sku: 'PACK-0003').total_quantity).to eq(0)

    at_minimum = Product.find_by!(sku: 'FOOD-0001')
    expect(at_minimum.total_quantity).to eq(at_minimum.minimum_quantity)
  end

  it 'does not add anything when loaded again' do
    expect { Rails.application.load_seed }
      .not_to(change { [User, Product, Warehouse, Inventory, StockMovement].map(&:count) })
  end
end

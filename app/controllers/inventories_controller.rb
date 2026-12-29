class InventoriesController < ApplicationController
  def index
    @filters = params.permit(:warehouse_id, :status)
    @inventories = filtered_inventories.includes(:product, :warehouse)
                                       .joins(:product)
                                       .order('products.name')
                                       .page(params[:page])
  end

  def show
    @inventory = Inventory.includes(:product, :warehouse).find(params.expect(:id))
  end

  private

  def filtered_inventories
    inventories = Inventory.where(@filters.slice(:warehouse_id).compact_blank)

    case @filters[:status]
    when 'low_stock' then inventories.low_stock
    when 'ok' then inventories.sufficient_stock
    else inventories
    end
  end
end

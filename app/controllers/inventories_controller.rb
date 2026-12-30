class InventoriesController < ApplicationController
  def index
    @filters = params.permit(:warehouse_id, :status)
    @inventories = filtered_inventories.includes(:product, :warehouse)
                                       .joins(:product)
                                       .order('products.name', :id)

    respond_to do |format|
      format.html { @inventories = @inventories.page(params[:page]) }
      format.csv { send_csv(t('.title')) }
    end
  end

  def show
    @inventory = Inventory.includes(:product, :warehouse).find(params.expect(:id))
  end

  private

  def filtered_inventories
    inventories = Inventory.in_warehouse(@filters[:warehouse_id])

    case @filters[:status]
    when 'low_stock' then inventories.low_stock
    when 'ok' then inventories.sufficient_stock
    else inventories
    end
  end
end

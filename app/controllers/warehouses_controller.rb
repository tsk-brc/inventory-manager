class WarehousesController < ApplicationController
  before_action :set_warehouse, only: %i[show edit update destroy]

  def index
    @filters = params.permit(:keyword)
    @warehouses = Warehouse.search(@filters[:keyword]).ordered.page(params[:page])
  end

  def show
    @inventories = @warehouse.inventories.includes(:product)
    @recent_movements = @warehouse.stock_movements.recent.includes(:product, :user).limit(10)
  end

  def new
    @warehouse = Warehouse.new
  end

  def edit; end

  def create
    @warehouse = Warehouse.new(warehouse_params)

    if @warehouse.save
      redirect_to @warehouse, notice: t('.success')
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @warehouse.update(warehouse_params)
      redirect_to @warehouse, notice: t('.success')
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    if @warehouse.destroy
      redirect_to warehouses_url, notice: t('.success'), status: :see_other
    else
      redirect_to @warehouse, alert: @warehouse.errors.full_messages.to_sentence
    end
  end

  private

  def set_warehouse
    @warehouse = Warehouse.find(params.expect(:id))
  end

  def warehouse_params
    params.expect(warehouse: %i[name address])
  end
end

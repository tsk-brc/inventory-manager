class ProductsController < ApplicationController
  before_action :set_product, only: %i[show edit update destroy]

  def index
    @filters = params.permit(:keyword)
    @products = Product.search(@filters[:keyword]).ordered.includes(:inventories)

    respond_to do |format|
      format.html { @products = @products.page(params[:page]) }
      format.csv { send_csv(t('.title')) }
    end
  end

  def show
    @inventories = @product.inventories.includes(:warehouse)
    @recent_movements = @product.stock_movements.recent.includes(:warehouse, :user).limit(10)
  end

  def new
    @product = Product.new
  end

  def edit; end

  def create
    @product = Product.new(product_params)

    if @product.save
      redirect_to @product, notice: t('.success')
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @product.update(product_params)
      redirect_to @product, notice: t('.success')
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    if @product.destroy
      redirect_to products_url, notice: t('.success'), status: :see_other
    else
      redirect_to @product, alert: @product.errors.full_messages.to_sentence
    end
  end

  private

  def set_product
    @product = Product.find(params.expect(:id))
  end

  def product_params
    params.expect(product: %i[name sku description minimum_quantity])
  end
end

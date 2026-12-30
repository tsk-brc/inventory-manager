class StockMovementsController < ApplicationController
  def index
    @filters = filter_params
    @stock_movements = filtered_stock_movements.recent.includes(:product, :warehouse, :user)

    respond_to do |format|
      format.html { @stock_movements = @stock_movements.page(params[:page]) }
      format.csv { send_csv(t('.title')) }
    end
  end

  def show
    @stock_movement = StockMovement.includes(:product, :warehouse, :user).find(params.expect(:id))
  end

  def new
    @stock_movement = StockMovement.new
  end

  def create
    service = StockMovementService.new(params: stock_movement_params, user: current_user)

    if service.call
      redirect_to service.movement, notice: t('.success')
    else
      @stock_movement = service.movement || StockMovement.new(stock_movement_params)
      flash.now[:alert] = service.error
      render :new, status: :unprocessable_content
    end
  end

  private

  def filtered_stock_movements
    StockMovement.with_operation_type(@filters[:operation_type])
                 .for_product(@filters[:product_id])
                 .in_warehouse(@filters[:warehouse_id])
                 .recorded_from(@filters[:date_from])
                 .recorded_until(@filters[:date_to])
  end

  # URLを書き換えて送れる値なので、解釈できない種別や日付は指定なしとして扱う
  def filter_params
    filters = params.permit(:operation_type, :product_id, :warehouse_id, :date_from, :date_to).to_h.compact_blank
    filters.delete(:operation_type) unless StockMovement.operation_types.key?(filters[:operation_type])
    filters.merge(date_from: parse_date(filters[:date_from]), date_to: parse_date(filters[:date_to]))
  end

  def parse_date(value)
    Date.strptime(value, '%Y-%m-%d') if value&.match?(/\A\d{4}-\d{2}-\d{2}\z/)
  rescue Date::Error
    nil
  end

  def stock_movement_params
    params.expect(stock_movement: %i[product_id warehouse_id quantity operation_type reason])
  end
end

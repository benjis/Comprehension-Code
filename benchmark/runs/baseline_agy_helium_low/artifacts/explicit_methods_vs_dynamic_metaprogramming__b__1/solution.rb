class OrderStatus
  STATUSES = %i[pending paid cancelled].freeze

  def initialize(status)
    @status = status
  end

  STATUSES.each do |status|
    define_method("#{status}?") do
      @status == status
    end
  end
end

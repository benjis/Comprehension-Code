class OrderStatus
  STATUSES = %i[pending paid cancelled].freeze

  def initialize(status)
    @status = status
  end

  STATUSES.each do |state|
    define_method("#{state}?") do
      @status == state
    end
  end
end

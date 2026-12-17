class OrderStatus
  def initialize(status)
    @status = status
  end

  %i[pending paid cancelled].each do |name|
    define_method(:"#{name}?") { @status == name }
  end
end

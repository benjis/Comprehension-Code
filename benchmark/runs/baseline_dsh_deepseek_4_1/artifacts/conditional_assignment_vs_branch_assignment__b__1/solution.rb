module TierLabeler
  def self.account_label(account)
    if account.annual_spend >= 50_000
      tier = :enterprise
    else
      tier = :standard
    end

    "tier:#{tier}"
  end
end

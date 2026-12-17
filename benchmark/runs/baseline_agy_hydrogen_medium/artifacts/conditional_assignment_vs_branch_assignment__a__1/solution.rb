module TierLabeler
  extend self

  def account_label(account)
    tier = if account.annual_spend >= 50_000
             :enterprise
           else
             :standard
           end
    "tier:#{tier}"
  end
end

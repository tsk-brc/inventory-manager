class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  def self.contains_pattern(keyword)
    # 引数なしのstripは全角スペースを取り除かない
    "%#{sanitize_sql_like(keyword.strip(" \t\n\u3000"))}%"
  end
end

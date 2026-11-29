theory Point_Oracle
  imports Complex_Main
begin

type_synonym ('x, 'y) oracle_world =
  "('x \<Rightarrow> 'y) \<times> ('x \<Rightarrow> 'y) \<times> ('x \<Rightarrow> bool) \<times> unit"

definition sample_world :: "'y \<Rightarrow> (('x \<Rightarrow> 'y) \<times> 'x) \<Rightarrow> ('x, 'y) oracle_world" where
  "sample_world c = (\<lambda>(H,s). (H, H(s := c), (\<lambda>x. x = s), ()))"

definition point_worlds :: "'y \<Rightarrow> ('x, 'y) oracle_world set" where
  "point_worlds c = range (sample_world c)"

lemma sample_injective: "inj (sample_world c)"
  by (auto simp: inj_def sample_world_def fun_eq_iff)

lemma worlds_finite: "finite (point_worlds c :: ('x::finite, 'y::finite) oracle_world set)"
  unfolding point_worlds_def by simp

lemma worlds_card:
  "card (point_worlds c :: ('x::finite, 'y::finite) oracle_world set) =
   card (UNIV :: (('x \<Rightarrow> 'y) \<times> 'x) set)"
  by (simp add: point_worlds_def card_image sample_injective)

definition point_mass :: "'y \<Rightarrow> ('x, 'y) oracle_world \<Rightarrow> real" where
  "point_mass c w = (if w \<in> point_worlds c then
     1 / real (card (point_worlds c :: ('x,'y) oracle_world set)) else 0)"

lemma mass_nonnegative: "0 \<le> point_mass c w"
  by (simp add: point_mass_def)

lemma mass_total:
  "sum (point_mass c) (point_worlds c :: ('x::finite, 'y::finite) oracle_world set) = 1"
proof -
  let ?W = "point_worlds c :: ('x,'y) oracle_world set"
  have "sum (point_mass c) ?W = (\<Sum>w\<in>?W. 1 / real (card ?W))"
    by (intro sum.cong) (simp_all add: point_mass_def)
  also have "\<dots> = 1" by (simp add: worlds_card)
  finally show ?thesis .
qed

lemma mass_total_tuple:
  "(\<Sum>(H,G,S,z)\<in>(point_worlds c :: ('x::finite,'y::finite) oracle_world set).
      point_mass c (H,G,S,z)) = 1"
proof -
  have "(\<lambda>(H,G,S,z). point_mass c (H,G,S,z)) =
        (point_mass c :: ('x,'y) oracle_world \<Rightarrow> real)"
    by (rule ext) (auto split: prod.splits)
  then show ?thesis by (simp only: mass_total)
qed

definition toggle_log :: "nat \<Rightarrow> (nat \<Rightarrow> bool) \<Rightarrow> (nat \<Rightarrow> bool)" where
  "toggle_log i l = l(i := \<not> l i)"

lemma toggle_twice [simp]: "toggle_log i (toggle_log i l) = l"
  by (simp add: toggle_log_def fun_eq_iff)

lemma toggle_injective: "inj (toggle_log i)"
  by (metis injI toggle_twice)

lemma toggles_commute: "toggle_log i (toggle_log j l) = toggle_log j (toggle_log i l)"
  by (auto simp: toggle_log_def fun_eq_iff)

end

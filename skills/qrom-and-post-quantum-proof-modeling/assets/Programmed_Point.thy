theory Programmed_Point
  imports Point_Oracle "Oneway2Hiding.O2H_Theorem"
begin

unbundle register_syntax

lemma off_point_agreement:
  "(H,G,S,z) \<in> point_worlds c \<Longrightarrow> x \<in> - Collect S \<Longrightarrow> H x = G x"
  by (auto simp: point_worlds_def sample_world_def)

locale point_adversary =
  fixes X :: "'x::finite update \<Rightarrow> 'mem update"
    and Y :: "'y::{finite,group_add} update \<Rightarrow> 'mem update"
    and d :: nat and init :: "'mem ell2"
    and E :: "'mem kraus_adv" and P :: "'mem update" and c :: 'y
  assumes registers: "mutually compatible (X,Y)"
    and depth: "0 < d"
    and initial: "norm init = 1"
    and contractive: "\<And>i. i < d+1 \<Longrightarrow> kf_bound (E i) \<le> id_cblinfun"
    and nonempty: "\<And>i. i < d+1 \<Longrightarrow> Rep_kraus_family (E i) \<noteq> {}"
    and terminating: "\<And>i. i < d+1 \<Longrightarrow> km_trace_preserving (kf_apply (E i))"
    and event: "is_Proj P"
begin

sublocale query: o2h_setting "TYPE('x)" "TYPE('y)" "TYPE('mem)" "TYPE(nat \<Rightarrow> bool)"
    X Y d init toggle_log id "\<lambda>_. True" "\<lambda>_. False"
  by unfold_locales
     (auto simp: registers depth initial toggle_injective toggles_commute toggle_log_def fun_eq_iff)

sublocale hop: o2h_theorem X Y d init toggle_log id "\<lambda>_. True" "\<lambda>_. False"
    "point_worlds c" "point_mass c" E P
  apply unfold_locales
  using mass_nonnegative mass_total_tuple worlds_finite off_point_agreement contractive nonempty event
  by auto

sublocale original: mixed_o2h X Y d init toggle_log id "\<lambda>_. True" "\<lambda>_. False"
    hop.carrier_H hop.distr_H E P
  apply unfold_locales
  using hop.distr_H_pos hop.distr_H_sum_1 hop.finite_carrier_H contractive nonempty event by auto

sublocale changed: mixed_o2h X Y d init toggle_log id "\<lambda>_. True" "\<lambda>_. False"
    hop.carrier_G hop.distr_G E P
  apply unfold_locales
  using hop.distr_G_pos hop.distr_G_sum_1 hop.finite_carrier_G contractive nonempty event by auto

theorem forced_point_gap:
  "\<bar>original.Pleft P - changed.Pleft P\<bar> \<le>
     4 * sqrt ((real d + 1) * Re (original.Pfind E))"
  using hop.mixed_o2h_term(1)[OF terminating] by (simp add: add.commute)

theorem forced_point_finding:
  assumes advantage: "\<epsilon> \<le> \<bar>original.Pleft P - changed.Pleft P\<bar>" and nonnegative: "0 \<le> \<epsilon>"
  shows "\<epsilon>^2 / (16 * (real d + 1)) \<le> Re (original.Pfind E)"
proof -
  let ?p = "Re (original.Pfind E)"
  have p: "0 \<le> ?p" using original.Pfind_pos[of E] by (simp add: less_eq_complex_def)
  have scale: "0 \<le> (real d + 1) * ?p" by (rule mult_nonneg_nonneg) (use p in auto)
  have "\<epsilon>^2 \<le> (4 * sqrt ((real d + 1) * ?p))^2"
    using advantage forced_point_gap nonnegative by (intro power_mono) auto
  also have "\<dots> = 16 * (real d + 1) * ?p"
    using scale by (simp add: power_mult_distrib algebra_simps)
  finally show ?thesis by (simp add: divide_le_eq mult.commute)
qed

end
end

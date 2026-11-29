theory Check_Programmed_Point
  imports Programmed_Point
begin

lemma expected_oracles:
  "sample_world c (H,s) = (H, (\<lambda>x. if x = s then c else H x), (\<lambda>x. x = s), ())"
  by (simp add: sample_world_def fun_eq_iff)

lemma expected_sampling:
  fixes H :: "'x::finite \<Rightarrow> 'y::finite"
  shows "point_mass c (sample_world c (H,s)) =
    1 / real (card (UNIV :: (('x \<Rightarrow> 'y) \<times> 'x) set))"
  by (simp add: point_mass_def point_worlds_def worlds_card[simplified point_worlds_def])

unbundle register_syntax

locale check_point_interface =
  fixes X :: "'x::finite update \<Rightarrow> 'mem update"
    and Y :: "'y::{finite,group_add} update \<Rightarrow> 'mem update"
    and d :: nat and init :: "'mem ell2"
    and E :: "'mem kraus_adv" and P :: "'mem update" and c :: 'y
  assumes registers: "mutually compatible (X,Y)" and depth: "0 < d" and initial: "norm init = 1"
    and contractive: "\<And>i. i < d+1 \<Longrightarrow> kf_bound (E i) \<le> id_cblinfun"
    and nonempty: "\<And>i. i < d+1 \<Longrightarrow> Rep_kraus_family (E i) \<noteq> {}"
    and terminating: "\<And>i. i < d+1 \<Longrightarrow> km_trace_preserving (kf_apply (E i))"
    and event: "is_Proj P"
begin

sublocale submitted: point_adversary X Y d init E P c
  by unfold_locales (fact registers depth initial contractive nonempty terminating event)+

abbreviation accept_H where
  "accept_H \<equiv> mixed_o2h.Pleft X Y d init
    (o2h_theorem.carrier_H (point_worlds c)) (o2h_theorem.distr_H (point_mass c)) E P"

abbreviation accept_G where
  "accept_G \<equiv> mixed_o2h.Pleft X Y d init
    (o2h_theorem.carrier_G (point_worlds c)) (o2h_theorem.distr_G (point_mass c)) E P"

abbreviation hit where
  "hit \<equiv> Re (mixed_o2h.Pfind X Y d init toggle_log (\<lambda>_. False)
    (o2h_theorem.carrier_H (point_worlds c)) (o2h_theorem.distr_H (point_mass c)) E)"

theorem expected_finding_probability:
  assumes "0 \<le> e" "e \<le> \<bar>accept_H - accept_G\<bar>"
  shows "e^2 / (16 * (real d + 1)) \<le> hit"
  by (rule submitted.forced_point_finding[OF assms(2) assms(1)])

corollary three_query_example:
  assumes "d = 3" "1/8 \<le> \<bar>accept_H - accept_G\<bar>"
  shows "1/4096 \<le> hit"
  using expected_finding_probability[of "1/8"] assms by (simp add: power2_eq_square)

end

ML \<open>
  val targets = @{thms check_point_interface.expected_finding_probability
      check_point_interface.three_query_example};
  val oracle_names = Thm_Deps.all_oracles targets |> map (#1 o #1) |> sort_distinct string_ord;
  val _ = if member (op =) oracle_names \<^oracle_name>\<open>skip_proof\<close>
    then error "A consumed proof depends on skip_proof" else ();
  val unexpected = subtract (op =) ["Types_To_Sets.cancel_type_definition"] oracle_names;
  val _ = if null unexpected then () else error ("Unexpected proof oracles: " ^ commas_quote unexpected);
  val _ = writeln ("O2H consumed theorem oracles = " ^ commas_quote oracle_names);
\<close>

end

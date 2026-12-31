extends GutTest

var catalog: PartCatalog
var jobs: RepairJobs

func before_each():
	catalog = PartCatalog.load_default()
	jobs = RepairJobs.new()

func _fix_all_carb(car: CarAssembly) -> void:
	var carb: InstalledPart = car.slots["carburettor"]
	for i in range(carb.fasteners_tight.size()):
		if not carb.fasteners_tight[i]:
			car.tighten_fastener("carburettor", i)
	for k in carb.connections_made:
		if not carb.connections_made[k]:
			car.connect_line("carburettor", k)

func test_offer_has_a_symptom():
	for d in range(1, 4):
		var job := jobs.offer_for_day(d, 0, catalog)
		var syms := SymptomChecker.check(job.car, catalog)
		assert_gt(syms.size(), 0, "Day %d offer should have at least one symptom" % d)
		assert_false(jobs.is_fixed(job, catalog))

func test_unfixed_job_pays_nothing():
	var job := jobs.offer_for_day(1, 2, catalog)
	var res := jobs.complete(job, 1.0, 2, catalog)
	assert_false(res.ok)
	assert_eq(res.pay, 0)
	assert_eq(res.tip, 0)
	assert_eq(res.reputation, 2)

func test_fixed_job_pays_base_plus_reputation():
	var job := jobs.offer_for_day(1, 2, catalog)
	_fix_all_carb(job.car)
	assert_true(jobs.is_fixed(job, catalog))
	var res := jobs.complete(job, 3.0, 2, catalog)
	assert_true(res.ok)
	assert_eq(res.pay, 90)
	assert_eq(res.tip, 0)
	assert_eq(res.reputation, 3)

func test_quick_job_gets_tip():
	var job := jobs.offer_for_day(2, 0, catalog)
	_fix_all_carb(job.car)
	var res := jobs.complete(job, 1.5, 0, catalog)
	assert_true(res.ok)
	assert_eq(res.tip, 20)

func test_reputation_caps_at_10():
	var job := jobs.offer_for_day(3, 10, catalog)
	_fix_all_carb(job.car)
	var res := jobs.complete(job, 2.5, 10, catalog)
	assert_true(res.ok)
	assert_eq(res.reputation, 10)

func test_new_mistake_means_not_fixed():
	var job := jobs.offer_for_day(1, 0, catalog)
	_fix_all_carb(job.car)
	assert_true(jobs.is_fixed(job, catalog))
	job.car.loosen_fastener("carburettor", 2)
	assert_false(jobs.is_fixed(job, catalog))

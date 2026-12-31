class_name GameState
extends RefCounted

var money: int = 800
var reputation: int = 0
var clock: GameClock = null
var inventory: Inventory = null
var store: Store = null
var newspaper: Newspaper = null
var cars: Array[OwnedCar] = []
var active_car_uid: int = 0
var ladder: RivalLadder = null
var hints_enabled: bool = true
var current_job: Dictionary = {}

static func new_game(catalog: PartCatalog) -> GameState:
	var s := GameState.new()
	s.money = 800
	s.reputation = 0
	s.clock = GameClock.new()
	s.inventory = Inventory.new()
	s.store = Store.new()
	s.newspaper = Newspaper.new()
	var starter := OwnedCar.create("Pippin Pup", CarAssembly.stock(catalog, "pippin_pup"))
	s.cars = [starter]
	s.active_car_uid = starter.uid
	s.ladder = RivalLadder.stock_class()
	s.hints_enabled = true
	s.current_job = {}
	return s

func active_car() -> OwnedCar:
	for c in cars:
		if c.uid == active_car_uid:
			return c
	if cars.size() > 0:
		active_car_uid = cars[0].uid
		return cars[0]
	return null

func advance_to_morning(_catalog: PartCatalog) -> Array[InstalledPart]:
	clock.sleep_until_morning()
	return store.deliver_due(clock, inventory)

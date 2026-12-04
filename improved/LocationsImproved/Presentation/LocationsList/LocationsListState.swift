enum LocationsListState: Equatable {
	case loading
	case loaded([LocationRowModel])
	case empty
	case failed(String)
}

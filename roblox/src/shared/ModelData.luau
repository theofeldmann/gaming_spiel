-- Von blender/bauen.py geschrieben: Teile, Mitte und Groesse jedes Modells in Studs
return {
	aufteiler = {
		{part = "haupt", mid = {0, 3.915, 0.026}, size = {6.807, 7.83, 6.191}, at = {0, 3.915, 0.026}},
		{part = "licht_signal", mid = {0, 0.455, 0}, size = {4.945, 0.218, 4.945}, at = {0, 0.455, 0}, licht = "8a48dc"},
		{part = "licht_warm", mid = {0, 3.064, 0.26}, size = {6.358, 2.345, 5.537}, at = {0, 3.064, 0.26}, licht = "ffb84d"},
		{part = "licht_green", mid = {0, 4.262, 0.181}, size = {5.455, 1.133, 5.836}, at = {0, 4.262, 0.181}, licht = "46d07f"},
		{part = "glas", mid = {0, 5.745, 0}, size = {4.012, 2.255, 4.012}, at = {0, 5.745, 0}, glas = true},
		{part = "licht_red", mid = {-2.255, 7.891, -2.255}, size = {0.311, 0.327, 0.327}, at = {-2.255, 7.891, -2.255}, licht = "d83c3c"},
		{part = "licht_orange", mid = {0, 2.891, -0.436}, size = {6.327, 0.691, 0.355}, at = {0, 2.891, -0.436}, licht = "ff7a2e"},
	},
	aufteiler_dreh = {
		{part = "licht_green", mid = {0.3, 0, 0}, size = {2.042, 2.778, 2.778}, at = {70.3, 0, 0}, licht = "46d07f"},
		{part = "haupt", mid = {0, 0, 0}, size = {2.4, 2.244, 1.65}, at = {70, 0, 0}},
		{part = "licht_diamond", mid = {0, 0.036, 0}, size = {0.545, 0.945, 0.472}, at = {70, 0.036, 0}, licht = "8fe6ff"},
	},
	bagger = {
		{part = "haupt", mid = {0, 6.295, -1.182}, size = {12.704, 12.699, 14.727}, at = {140, 6.295, -1.182}},
		{part = "licht_warm", mid = {0, 6.328, -1.646}, size = {12.509, 4.899, 11.51}, at = {140, 6.328, -1.646}, licht = "ffb84d"},
		{part = "glas", mid = {-2.6, 9.641, 0}, size = {6.691, 5.754, 6.691}, at = {137.4, 9.641, 0}, glas = true},
		{part = "licht_cyan", mid = {-2.6, 7.709, 2.182}, size = {1.818, 0.27, 0.371}, at = {137.4, 7.709, 2.182}, licht = "5ef2ff"},
		{part = "licht_orange", mid = {0, 8.061, -5.007}, size = {11.273, 3.208, 8.124}, at = {140, 8.061, -5.007}, licht = "ff7a2e"},
	},
	bagger_arm = {
		{part = "haupt", mid = {0, 2.827, 6.58}, size = {5.5, 10.66, 15.046}, at = {210, 2.827, 6.58}},
		{part = "licht_warm", mid = {0, 6.055, 5.964}, size = {0.208, 3.164, 5.874}, at = {210, 6.055, 5.964}, licht = "ffb84d"},
	},
	band = {
		{part = "haupt", mid = {0, 1.109, 0}, size = {4.732, 2.364, 6.015}, at = {280, 1.109, 0}},
		{part = "licht_signal", mid = {0, 2, 0}, size = {4.4, 0.182, 6.015}, at = {280, 2, 0}, licht = "8a48dc"},
	},
	baum1 = {
		{part = "haupt", mid = {0.001, 4.595, 0.178}, size = {9.447, 15.444, 8.838}, at = {350.001, 4.595, 0.178}},
	},
	baum2 = {
		{part = "haupt", mid = {0.08, 4.694, -0.041}, size = {9.545, 15.642, 8.724}, at = {420.08, 4.694, -0.041}},
	},
	baum3 = {
		{part = "haupt", mid = {0.149, 3.905, -0.127}, size = {9.628, 14.065, 8.798}, at = {490.149, 3.905, -0.127}},
	},
	besen = {
		{part = "haupt", mid = {0, 0.787, 0.002}, size = {1.712, 4.004, 0.386}, at = {560, 0.787, 0.002}},
		{part = "licht_warm", mid = {0, -1.242, 0}, size = {0.18, 0.189, 0.189}, at = {560, -1.242, 0}, licht = "ffb84d"},
		{part = "licht_cyan", mid = {0, 2.079, 0.189}, size = {1.512, 0.081, 0.054}, at = {560, 2.079, 0.189}, licht = "5ef2ff"},
	},
	block_beton = {
		{part = "haupt", mid = {0, 0.755, 0}, size = {1.673, 1.436, 1.673}, at = {630, 0.755, 0}},
	},
	block_eisen = {
		{part = "haupt", mid = {0, 0.755, 0}, size = {1.673, 1.436, 1.673}, at = {0, 0.755, 70}},
	},
	block_eisenblech = {
		{part = "haupt", mid = {0, 0.691, 0}, size = {1.673, 1.309, 1.782}, at = {70, 0.691, 70}},
	},
	block_glas = {
		{part = "haupt", mid = {0, 0.755, 0}, size = {1.673, 1.436, 1.673}, at = {140, 0.755, 70}},
	},
	block_gold = {
		{part = "haupt", mid = {0, 0.755, 0}, size = {1.673, 1.436, 1.673}, at = {210, 0.755, 70}},
	},
	block_kupfer = {
		{part = "haupt", mid = {0, 0.755, 0}, size = {1.673, 1.436, 1.673}, at = {280, 0.755, 70}},
	},
	block_kupferblech = {
		{part = "haupt", mid = {0, 0.691, 0}, size = {1.673, 1.309, 1.782}, at = {350, 0.691, 70}},
	},
	block_ring = {
		{part = "haupt", mid = {0, 1.218, 0}, size = {1.673, 2.364, 1.673}, at = {420, 1.218, 70}},
	},
	block_stahl = {
		{part = "haupt", mid = {0, 0.755, 0}, size = {1.673, 1.436, 1.673}, at = {490, 0.755, 70}},
	},
	block_traeger = {
		{part = "haupt", mid = {0, 0.655, 0}, size = {1.818, 1.127, 1.891}, at = {560, 0.655, 70}},
	},
	block_ziegel = {
		{part = "haupt", mid = {0, 0.755, 0}, size = {1.673, 1.436, 1.673}, at = {630, 0.755, 70}},
	},
	blume = {
		{part = "haupt", mid = {0, 0.459, 0.054}, size = {0.913, 1.37, 0.685}, at = {0, 0.459, 140.054}},
	},
	boeller = {
		{part = "haupt", mid = {0, 0.2, 0}, size = {0.463, 1.318, 0.475}, at = {70, 0.2, 140}},
		{part = "licht_warm", mid = {0.148, 0.891, 0.027}, size = {0.154, 0.162, 0.162}, at = {70.148, 0.891, 140.027}, licht = "ffb84d"},
	},
	bohrer = {
		{part = "haupt", mid = {0, 1.08, 0}, size = {1.08, 2.754, 0.81}, at = {140, 1.08, 140}},
		{part = "licht_warm", mid = {0, 0.594, 0}, size = {0.907, 0.086, 0.907}, at = {140, 0.594, 140}, licht = "ffb84d"},
	},
	brecher = {
		{part = "haupt", mid = {0, 3.67, 0}, size = {7.037, 7.34, 6.14}, at = {210, 3.67, 140}},
		{part = "licht_signal", mid = {0, 0.455, 0}, size = {4.945, 0.218, 4.945}, at = {210, 0.455, 140}, licht = "8a48dc"},
		{part = "licht_warm", mid = {0, 3.317, 0.26}, size = {6.542, 2.852, 5.537}, at = {210, 3.317, 140.26}, licht = "ffb84d"},
		{part = "licht_orange", mid = {0, 4.29, -1.537}, size = {6.509, 0.783, 0.449}, at = {210, 4.29, 138.463}, licht = "ff7a2e"},
	},
	brecher_dreh = {
		{part = "haupt", mid = {0, 0, 0}, size = {3.491, 2.036, 2.013}, at = {280, 0, 140}},
	},
	busch = {
		{part = "haupt", mid = {0.017, 1.075, 0.009}, size = {4.379, 2.815, 3.876}, at = {350.017, 1.075, 140.009}},
	},
	dieb = {
		{part = "haupt", mid = {1.502, 4.737, -0.445}, size = {8.989, 9.731, 5.509}, at = {421.502, 4.737, 139.555}},
		{part = "licht_white", mid = {0.091, 6.436, 2.138}, size = {1.548, 0.175, 0.175}, at = {420.091, 6.436, 142.138}, licht = "dcdde2"},
	},
	dock = {
		{part = "haupt", mid = {0, 3.574, -0.09}, size = {6.244, 7.147, 6.319}, at = {490, 3.574, 139.91}},
		{part = "licht_signal", mid = {0, 0.455, 0}, size = {4.945, 0.218, 4.945}, at = {490, 0.455, 140}, licht = "8a48dc"},
		{part = "licht_warm", mid = {0, 3.064, 0.26}, size = {5.018, 2.345, 5.537}, at = {490, 3.064, 140.26}, licht = "ffb84d"},
		{part = "licht_cyan", mid = {0, 4.902, 0}, size = {4.567, 4.051, 4.542}, at = {490, 4.902, 140}, licht = "5ef2ff"},
		{part = "licht_red", mid = {0, 5.673, -2.764}, size = {0.195, 0.186, 0.218}, at = {490, 5.673, 137.236}, licht = "d83c3c"},
	},
	dock2 = {
		{part = "haupt", mid = {0, 3.574, -0.09}, size = {6.244, 7.147, 6.319}, at = {560, 3.574, 139.91}},
		{part = "licht_signal", mid = {0, 0.455, 0}, size = {4.945, 0.218, 4.945}, at = {560, 0.455, 140}, licht = "8a48dc"},
		{part = "licht_warm", mid = {0, 4.409, 0.26}, size = {5.018, 5.036, 5.537}, at = {560, 4.409, 140.26}, licht = "ffb84d"},
		{part = "licht_red", mid = {0, 5.673, -2.764}, size = {0.195, 0.186, 0.218}, at = {560, 5.673, 137.236}, licht = "d83c3c"},
	},
	edelstein = {
		{part = "haupt", mid = {0.045, 0.689, 0.023}, size = {2.14, 1.24, 1.533}, at = {630.045, 0.689, 140.023}},
	},
	einwurf = {
		{part = "haupt", mid = {0, 2.618, 0}, size = {6.244, 5.236, 6.14}, at = {0, 2.618, 210}},
		{part = "licht_signal", mid = {0, 2.103, 0}, size = {4.945, 3.514, 4.945}, at = {0, 2.103, 210}, licht = "8a48dc"},
		{part = "licht_warm", mid = {0, 3.064, 0.26}, size = {5.018, 2.345, 5.537}, at = {0, 3.064, 210.26}, licht = "ffb84d"},
		{part = "licht_green", mid = {0, 4.489, 0}, size = {5.6, 1.809, 5.564}, at = {0, 4.489, 210}, licht = "46d07f"},
	},
	erz_diamant = {
		{part = "haupt", mid = {0.11, 1.774, 0.041}, size = {6.109, 4.939, 4.479}, at = {70.11, 1.774, 210.041}},
		{part = "licht_diamond", mid = {0.734, 2.659, 0.159}, size = {4.633, 2.54, 1.784}, at = {70.734, 2.659, 210.158}, licht = "8fe6ff"},
	},
	erz_eisen = {
		{part = "haupt", mid = {0.11, 1.206, -0.199}, size = {6.109, 3.802, 4.958}, at = {140.11, 1.206, 209.801}},
	},
	erz_gold = {
		{part = "haupt", mid = {0.11, 1.704, 0.041}, size = {6.109, 4.799, 4.479}, at = {210.11, 1.704, 210.041}},
	},
	erz_kohle = {
		{part = "haupt", mid = {0.11, 1.206, 0.041}, size = {6.109, 3.802, 4.479}, at = {280.11, 1.206, 210.041}},
	},
	erz_kupfer = {
		{part = "haupt", mid = {0.11, 1.75, 0.041}, size = {6.109, 4.89, 4.479}, at = {350.11, 1.75, 210.041}},
	},
	fels = {
		{part = "haupt", mid = {0.298, 0.435, -0.003}, size = {5.521, 2.853, 4.366}, at = {420.298, 0.435, 209.997}},
	},
	gartenhaus = {
		{part = "haupt", mid = {0, 8.7, 0.232}, size = {16.691, 19.182, 15.535}, at = {490, 8.7, 210.232}},
		{part = "licht_warm", mid = {1.009, 6.364, 0}, size = {11.836, 3.455, 11.6}, at = {491.009, 6.364, 210}, licht = "ffb84d"},
	},
	hammer = {
		{part = "haupt", mid = {0, 0.664, -0.011}, size = {1.943, 5.26, 0.777}, at = {560, 0.664, 209.989}},
	},
	hebel = {
		{part = "haupt", mid = {0, 1.691, 0}, size = {3.2, 5.564, 3.2}, at = {630, 1.691, 210}},
		{part = "licht_green", mid = {0, 2.182, 1.127}, size = {0.346, 0.364, 0.364}, at = {630, 2.182, 211.127}, licht = "46d07f"},
	},
	kapsel_eisenerz = {
		{part = "haupt", mid = {0, 0.727, 0}, size = {1.462, 1.462, 2.4}, at = {0, 0.727, 280}},
	},
	kapsel_erde = {
		{part = "haupt", mid = {0, 0.727, 0}, size = {1.462, 1.462, 2.4}, at = {70, 0.727, 280}},
	},
	kapsel_golderz = {
		{part = "haupt", mid = {0, 0.727, 0}, size = {1.462, 1.462, 2.4}, at = {140, 0.727, 280}},
	},
	kapsel_kies = {
		{part = "haupt", mid = {0, 0.727, 0}, size = {1.462, 1.462, 2.4}, at = {210, 0.727, 280}},
	},
	kapsel_kohle = {
		{part = "haupt", mid = {0, 0.727, 0}, size = {1.462, 1.462, 2.4}, at = {280, 0.727, 280}},
	},
	kapsel_kupfererz = {
		{part = "haupt", mid = {0, 0.727, 0}, size = {1.462, 1.462, 2.4}, at = {350, 0.727, 280}},
	},
	kapsel_lehm = {
		{part = "haupt", mid = {0, 0.727, 0}, size = {1.462, 1.462, 2.4}, at = {420, 0.727, 280}},
	},
	kapsel_sand = {
		{part = "haupt", mid = {0, 0.727, 0}, size = {1.462, 1.462, 2.4}, at = {490, 0.727, 280}},
	},
	kapsel_stein = {
		{part = "haupt", mid = {0, 0.727, 0}, size = {1.462, 1.462, 2.4}, at = {560, 0.727, 280}},
	},
	kapsel_tief = {
		{part = "haupt", mid = {0, 0.727, 0}, size = {1.462, 1.462, 2.4}, at = {630, 0.727, 280}},
	},
	karre = {
		{part = "haupt", mid = {-0.009, 1.704, -0.385}, size = {3.996, 3.662, 9.898}, at = {-0.009, 1.704, 349.615}},
	},
	kiste = {
		{part = "haupt", mid = {0, 0.473, 0}, size = {2.255, 0.945, 2.255}, at = {70, 0.473, 350}},
	},
	krause = {
		{part = "haupt", mid = {0, -0.5, 0.104}, size = {2.524, 3.509, 2.483}, at = {140, -0.5, 350.104}},
	},
	krone = {
		{part = "haupt", mid = {0.046, 0.836, 0}, size = {1.908, 1.2, 1.766}, at = {210.046, 0.836, 350}},
		{part = "licht_diamond", mid = {-0.218, 1.309, 0}, size = {1.564, 0.255, 1.766}, at = {209.782, 1.309, 350}, licht = "8fe6ff"},
	},
	kurve_l = {
		{part = "haupt", mid = {0.503, 1.109, 0.503}, size = {5.351, 2.364, 5.351}, at = {280.503, 1.109, 350.503}},
		{part = "licht_signal", mid = {0.408, 2, 0.408}, size = {5.234, 0.182, 5.234}, at = {280.408, 2, 350.408}, licht = "8a48dc"},
	},
	kurve_r = {
		{part = "haupt", mid = {-0.503, 1.109, 0.503}, size = {5.351, 2.364, 5.351}, at = {349.497, 1.109, 350.503}},
		{part = "licht_signal", mid = {-0.408, 2, 0.408}, size = {5.234, 0.182, 5.234}, at = {349.592, 2, 350.408}, licht = "8a48dc"},
	},
	laden_dinge = {
		{part = "haupt", mid = {0, 7.291, 0}, size = {10.637, 14.582, 10.56}, at = {420, 7.291, 350}},
		{part = "licht_warm", mid = {0, 4.442, 0}, size = {10.468, 8.291, 10.503}, at = {420, 4.442, 350}, licht = "ffb84d"},
	},
	laden_figur = {
		{part = "haupt", mid = {0, 6.729, 0}, size = {10.637, 13.459, 10.56}, at = {490, 6.729, 350}},
		{part = "licht_pink", mid = {0, 4.442, 0}, size = {10.468, 8.291, 10.503}, at = {490, 4.442, 350}, licht = "ff7ad9"},
	},
	laden_maschinen = {
		{part = "haupt", mid = {0, 7.456, 0}, size = {10.637, 14.913, 10.56}, at = {560, 7.456, 350}},
		{part = "licht_cyan", mid = {0, 6.624, 0}, size = {10.468, 12.655, 10.503}, at = {560, 6.624, 350}, licht = "5ef2ff"},
	},
	laterne = {
		{part = "haupt", mid = {0, 4.727, 0}, size = {1.914, 12.364, 1.964}, at = {630, 4.727, 350}},
		{part = "licht_warm", mid = {0, 8.945, 0}, size = {0.909, 1.236, 0.909}, at = {630, 8.945, 350}, licht = "ffb84d"},
	},
	loeffel = {
		{part = "haupt", mid = {0, 0.813, 0.013}, size = {0.599, 2.63, 0.268}, at = {0, 0.813, 420.013}},
	},
	luke_station = {
		{part = "haupt", mid = {-0.691, 3.727, 0}, size = {7.273, 9.636, 5.892}, at = {69.309, 3.727, 420}},
		{part = "licht_signal", mid = {0, -0.436, 0}, size = {5.491, 0.242, 5.491}, at = {70, -0.436, 420}, licht = "8a48dc"},
		{part = "licht_lilac", mid = {0, 3.709, 0}, size = {3.038, 0.109, 3.055}, at = {70, 3.709, 420}, licht = "c9a6ff"},
		{part = "licht_cyan", mid = {-0.08, 2.018, 2.264}, size = {1.12, 0.568, 0.093}, at = {69.92, 2.018, 422.264}, licht = "5ef2ff"},
	},
	luke_verkauf = {
		{part = "haupt", mid = {-0.691, 3.727, 0}, size = {7.273, 9.636, 5.892}, at = {139.309, 3.727, 420}},
		{part = "licht_warm", mid = {0, 1.603, 0}, size = {5.491, 4.321, 5.491}, at = {140, 1.603, 420}, licht = "ffb84d"},
	},
	mini_fahr = {
		{part = "haupt", mid = {0, 1.355, 0.331}, size = {2.327, 2.964, 2.72}, at = {210, 1.355, 420.331}},
		{part = "licht_warm", mid = {0.062, 2.023, -0.076}, size = {0.984, 1.946, 1.68}, at = {210.062, 2.023, 419.924}, licht = "ffb84d"},
		{part = "licht_orange", mid = {0, 1.12, -1.042}, size = {0.844, 0.219, 0.37}, at = {210, 1.12, 418.958}, licht = "ff7a2e"},
	},
	mini_flug = {
		{part = "haupt", mid = {0, 1.11, 0}, size = {2.247, 2.73, 2.231}, at = {280, 1.11, 420}},
		{part = "licht_pink", mid = {0, 1.417, 0}, size = {1.472, 2.432, 1.189}, at = {280, 1.417, 420}, licht = "ff7ad9"},
		{part = "licht_cyan", mid = {0.032, 1.131, 0}, size = {2.147, 1.042, 2.186}, at = {280.032, 1.131, 420}, licht = "5ef2ff"},
		{part = "licht_warm", mid = {0, 0.402, -0.443}, size = {2.007, 0.052, 0.191}, at = {280, 0.402, 419.557}, licht = "ffb84d"},
		{part = "licht_orange", mid = {0, 0.23, -0.45}, size = {1.993, 0.343, 0.174}, at = {280, 0.23, 419.549}, licht = "ff7a2e"},
	},
	minibagger = {
		{part = "haupt", mid = {0, 5.15, 0.073}, size = {9.888, 9.863, 9.962}, at = {350, 5.15, 420.073}},
		{part = "licht_signal", mid = {0, 2.233, 0}, size = {5.232, 0.411, 5.232}, at = {350, 2.233, 420}, licht = "8a48dc"},
		{part = "licht_warm", mid = {0, 3.729, 0}, size = {9.731, 3.806, 9.667}, at = {350, 3.729, 420}, licht = "ffb84d"},
		{part = "licht_orange", mid = {0, 1.091, -0.836}, size = {6.522, 1.382, 5.727}, at = {350, 1.091, 419.164}, licht = "ff7a2e"},
		{part = "glas", mid = {0, 7.271, -0.182}, size = {6.255, 5.379, 6.255}, at = {350, 7.271, 419.818}, glas = true},
		{part = "licht_green", mid = {-0.545, 5.564, 2}, size = {0.143, 0.136, 0.16}, at = {349.455, 5.564, 422}, licht = "46d07f"},
		{part = "licht_red", mid = {0.182, 5.564, 2}, size = {0.143, 0.136, 0.16}, at = {350.182, 5.564, 422}, licht = "d83c3c"},
		{part = "licht_cyan", mid = {0.545, 5.564, 2}, size = {0.143, 0.136, 0.16}, at = {350.545, 5.564, 422}, licht = "5ef2ff"},
	},
	minibagger_arm = {
		{part = "haupt", mid = {0, 0.359, 3.434}, size = {2.385, 6.27, 7.915}, at = {420, 0.359, 423.434}},
		{part = "licht_warm", mid = {0, 2.618, 2.255}, size = {0.138, 1.309, 1.296}, at = {420, 2.618, 422.255}, licht = "ffb84d"},
	},
	mischer = {
		{part = "haupt", mid = {0, 2.907, 0}, size = {6.244, 5.814, 6.14}, at = {490, 2.907, 420}},
		{part = "licht_signal", mid = {0, 0.455, 0}, size = {4.945, 0.218, 4.945}, at = {490, 0.455, 420}, licht = "8a48dc"},
		{part = "licht_warm", mid = {0, 3.469, 0.244}, size = {5.018, 3.156, 5.568}, at = {490, 3.469, 420.244}, licht = "ffb84d"},
		{part = "licht_cyan", mid = {0, 3.709, 1.548}, size = {5.454, 1.97, 2.588}, at = {490, 3.709, 421.548}, licht = "5ef2ff"},
		{part = "licht_orange", mid = {0, 4.727, -3.127}, size = {0.582, 0.567, 1.105}, at = {490, 4.727, 416.873}, licht = "ff7a2e"},
	},
	mischer_dreh = {
		{part = "haupt", mid = {0, 0, 0.109}, size = {4.218, 4.218, 3.855}, at = {560, 0, 420.109}},
		{part = "licht_cyan", mid = {0, 0, -1.345}, size = {3.104, 2.705, 0.218}, at = {560, 0, 418.655}, licht = "5ef2ff"},
	},
	ofen = {
		{part = "haupt", mid = {0, 4.236, 0}, size = {6.244, 8.473, 6.14}, at = {630, 4.236, 420}},
		{part = "licht_signal", mid = {0, 0.455, 0}, size = {4.945, 0.218, 4.945}, at = {630, 0.455, 420}, licht = "8a48dc"},
		{part = "licht_warm", mid = {0, 5.091, 0.214}, size = {5.063, 6.4, 5.629}, at = {630, 5.091, 420.214}, licht = "ffb84d"},
		{part = "licht_orange", mid = {0, 5.518, 0.703}, size = {2.255, 1.8, 3.66}, at = {630, 5.518, 420.703}, licht = "ff7a2e"},
	},
	pokal = {
		{part = "haupt", mid = {0, 1, -0.006}, size = {2.473, 2, 1.588}, at = {0, 1, 489.994}},
	},
	presse = {
		{part = "haupt", mid = {0, 4.382, 0}, size = {6.244, 8.764, 6.14}, at = {70, 4.382, 490}},
		{part = "licht_signal", mid = {0, 0.455, 0}, size = {4.945, 0.218, 4.945}, at = {70, 0.455, 490}, licht = "8a48dc"},
		{part = "licht_warm", mid = {0, 5.564, 0.26}, size = {5.018, 7.345, 5.537}, at = {70, 5.564, 490.26}, licht = "ffb84d"},
		{part = "licht_cyan", mid = {-1.364, 7.877, 2.226}, size = {0.764, 0.328, 0.101}, at = {68.636, 7.877, 492.226}, licht = "5ef2ff"},
	},
	presse_dreh = {
		{part = "haupt", mid = {0, 0.527, 0}, size = {4.128, 2.509, 2.982}, at = {140, 0.527, 490}},
		{part = "licht_warm", mid = {0, 1.171, 0}, size = {3.633, 0.032, 0.44}, at = {140, 1.171, 490}, licht = "ffb84d"},
	},
	rakete = {
		{part = "haupt", mid = {-0, 3.232, -0.34}, size = {3.528, 7.245, 2.81}, at = {210, 3.232, 489.66}},
		{part = "licht_cyan", mid = {0, 2.909, 1.055}, size = {0.545, 0.545, 0.073}, at = {210, 2.909, 491.055}, licht = "5ef2ff"},
		{part = "licht_warm", mid = {0, -0.051, 0}, size = {0.67, 0.049, 0.68}, at = {210, -0.051, 490}, licht = "ffb84d"},
		{part = "licht_orange", mid = {0, -0.7, 0}, size = {0.618, 1.175, 0.603}, at = {210, -0.7, 490}, licht = "ff7a2e"},
	},
	rampe = {
		{part = "haupt", mid = {0, 4.509, 0}, size = {6.066, 9.018, 5.667}, at = {280, 4.509, 490}},
		{part = "licht_warm", mid = {0, 1.745, 0}, size = {5.455, 0.208, 5.425}, at = {280, 1.745, 490}, licht = "ffb84d"},
		{part = "licht_orange", mid = {0, 2.327, 0}, size = {2.182, 0.109, 2.182}, at = {280, 2.327, 490}, licht = "ff7a2e"},
		{part = "licht_red", mid = {0, 9.091, 2.036}, size = {4.709, 0.364, 0.364}, at = {280, 9.091, 492.036}, licht = "d83c3c"},
		{part = "licht_green", mid = {-0.091, 7.935, 2.265}, size = {1.273, 0.48, 0.036}, at = {279.909, 7.935, 492.265}, licht = "46d07f"},
	},
	roboter = {
		{part = "haupt", mid = {0, 1.912, 0.121}, size = {4.8, 3.812, 3.96}, at = {350, 1.912, 490.121}},
		{part = "licht_cyan", mid = {0, 1.375, 0}, size = {3.686, 2.208, 3.698}, at = {350, 1.375, 490}, licht = "5ef2ff"},
		{part = "licht_pink", mid = {0, 3.927, 0}, size = {0.346, 0.364, 0.364}, at = {350, 3.927, 490}, licht = "ff7ad9"},
		{part = "licht_warm", mid = {0, 0.38, -1.178}, size = {2.933, 0.102, 0.316}, at = {350, 0.38, 488.822}, licht = "ffb84d"},
		{part = "licht_orange", mid = {0, 0.101, -1.196}, size = {2.909, 0.572, 0.296}, at = {350, 0.101, 488.804}, licht = "ff7a2e"},
	},
	roboter2 = {
		{part = "haupt", mid = {0, 1.403, 0}, size = {5.292, 5.496, 4.016}, at = {420, 1.403, 490}},
		{part = "licht_warm", mid = {0, 2.453, 0}, size = {4.797, 3.822, 3.897}, at = {420, 2.453, 490}, licht = "ffb84d"},
		{part = "licht_orange", mid = {0, 1.027, -0.364}, size = {4.764, 0.76, 0.39}, at = {420, 1.027, 489.636}, licht = "ff7a2e"},
	},
	roboterarm = {
		{part = "haupt", mid = {0, -0.416, 1.133}, size = {1.091, 2.032, 2.92}, at = {490, -0.416, 491.133}},
	},
	rucksack = {
		{part = "haupt", mid = {0, 0.088, 0}, size = {3.559, 2.201, 0.886}, at = {560, 0.088, 490}},
		{part = "licht_cyan", mid = {0, 0.432, 0.297}, size = {0.648, 0.27, 0.081}, at = {560, 0.432, 490.297}, licht = "5ef2ff"},
		{part = "licht_warm", mid = {0, -0.503, 0}, size = {2.052, 0.744, 0.864}, at = {560, -0.503, 490}, licht = "ffb84d"},
		{part = "licht_orange", mid = {0, -1.148, 0}, size = {1.458, 0.513, 0.263}, at = {560, -1.148, 490}, licht = "ff7a2e"},
		{part = "licht_red", mid = {0, 1.242, 0}, size = {0.18, 0.189, 0.189}, at = {560, 1.242, 490}, licht = "d83c3c"},
	},
	schaufelrad = {
		{part = "haupt", mid = {0, 11.745, 3.418}, size = {17.818, 23.564, 34.909}, at = {630, 11.745, 493.418}},
		{part = "licht_warm", mid = {0, 7.55, 2.915}, size = {17.085, 3.373, 32.716}, at = {630, 7.55, 492.915}, licht = "ffb84d"},
		{part = "glas", mid = {-3.6, 13.975, 0}, size = {7.855, 5.695, 7.855}, at = {626.4, 13.975, 490}, glas = true},
		{part = "licht_cyan", mid = {-3.6, 12.218, 2.545}, size = {2.4, 0.305, 0.435}, at = {626.4, 12.218, 492.545}, licht = "5ef2ff"},
		{part = "licht_orange", mid = {0, 8.545, -14.618}, size = {12.073, 1.134, 2.211}, at = {630, 8.545, 475.382}, licht = "ff7a2e"},
		{part = "licht_red", mid = {0, 23.818, -1.818}, size = {0.873, 0.873, 0.873}, at = {630, 23.818, 488.182}, licht = "d83c3c"},
	},
	schaufelrad_dreh = {
		{part = "haupt", mid = {0, 0, 0}, size = {3.491, 14.982, 14.276}, at = {0, 0, 560}},
		{part = "licht_warm", mid = {0, 0, 0}, size = {2.826, 3.055, 3.055}, at = {0, 0, 560}, licht = "ffb84d"},
	},
	schmiede = {
		{part = "haupt", mid = {0, 4.036, -0.127}, size = {6.662, 8.073, 6.393}, at = {70, 4.036, 559.873}},
		{part = "licht_signal", mid = {0, 0.455, 0}, size = {4.945, 0.218, 4.945}, at = {70, 0.455, 560}, licht = "8a48dc"},
		{part = "licht_warm", mid = {0, 3.636, 0.202}, size = {6.212, 3.491, 5.652}, at = {70, 3.636, 560.202}, licht = "ffb84d"},
		{part = "licht_diamond", mid = {-0.196, 6.509, 0}, size = {1.357, 0.189, 1.549}, at = {69.804, 6.509, 560}, licht = "8fe6ff"},
		{part = "glas", mid = {0, 6.118, 0}, size = {3.636, 1.909, 3.636}, at = {70, 6.118, 560}, glas = true},
		{part = "licht_red", mid = {0, 7.236, -0.336}, size = {2.474, 0.136, 2.178}, at = {70, 7.236, 559.664}, licht = "d83c3c"},
		{part = "licht_orange", mid = {0, 2.818, -0.364}, size = {6.182, 0.691, 0.355}, at = {70, 2.818, 559.636}, licht = "ff7a2e"},
	},
	scholle = {
		{part = "haupt", mid = {-0.002, -0.555, 0.001}, size = {1.006, 1.109, 1.007}, at = {139.998, -0.555, 560.001}},
	},
	sortierer = {
		{part = "haupt", mid = {0, 3.353, 0}, size = {5.796, 6.705, 5.721}, at = {210, 3.353, 560}},
		{part = "licht_pink", mid = {0, 3.8, 0}, size = {5.236, 4.873, 5.236}, at = {210, 3.8, 560}, licht = "ff7ad9"},
		{part = "licht_cyan", mid = {0, 6.436, 0.255}, size = {0.509, 0.509, 0.509}, at = {210, 6.436, 560.255}, licht = "5ef2ff"},
	},
	spaten = {
		{part = "haupt", mid = {0, 0.964, 0}, size = {1.026, 4.228, 0.243}, at = {280, 0.964, 560}},
	},
	spitzhacke = {
		{part = "haupt", mid = {0, 0.756, 0}, size = {2.883, 3.672, 0.324}, at = {350, 0.756, 560}},
	},
	startplatz = {
		{part = "haupt", mid = {0, 6.977, 0}, size = {17.091, 13.955, 17.091}, at = {420, 6.977, 560}},
		{part = "licht_signal", mid = {0, 0.757, 0}, size = {16.364, 0.478, 16.364}, at = {420, 0.757, 560}, licht = "8a48dc"},
		{part = "licht_cyan", mid = {0, 6.943, -0.335}, size = {11.127, 12.312, 11.798}, at = {420, 6.943, 559.665}, licht = "5ef2ff"},
		{part = "licht_warm", mid = {0, 3.709, -4.8}, size = {15.5, 0.044, 0.6}, at = {420, 3.709, 555.2}, licht = "ffb84d"},
		{part = "licht_orange", mid = {0, 3.136, -4.8}, size = {15.455, 1.036, 0.532}, at = {420, 3.136, 555.2}, licht = "ff7a2e"},
	},
	station1 = {
		{part = "haupt", mid = {0, 0, 0}, size = {36.96, 36.72, 36.96}, at = {490, 0, 560}},
		{part = "licht_warm", mid = {0, 4.32, 0}, size = {3, 3, 3}, at = {490, 4.32, 560}, licht = "ffb84d"},
	},
	station2 = {
		{part = "haupt", mid = {0, -10.723, 0}, size = {35.898, 14.697, 35.898}, at = {560, -10.723, 560}},
	},
	station3 = {
		{part = "haupt", mid = {0, 13.798, 0}, size = {30.57, 8.529, 30.57}, at = {630, 13.798, 560}},
	},
	station4 = {
		{part = "haupt", mid = {-0.019, 0, 18.285}, size = {16.238, 16.2, 5.43}, at = {-0.019, 0, 648.285}},
	},
	station5 = {
		{part = "haupt", mid = {0, 3.361, 0}, size = {36.597, 11.83, 36.597}, at = {70, 3.361, 630}},
	},
	station6 = {
		{part = "haupt", mid = {0, 8.858, 0}, size = {50.201, 38.685, 48.021}, at = {140, 8.858, 630}},
		{part = "licht_warm", mid = {0, 0, 0}, size = {53.147, 21.495, 50.839}, at = {140, 0, 630}, licht = "ffb84d"},
		{part = "licht_signal", mid = {0, 28.5, 0}, size = {1.92, 1.92, 1.92}, at = {140, 28.5, 630}, licht = "8a48dc"},
	},
	truhe = {
		{part = "haupt", mid = {-0.072, 2.442, 0.775}, size = {7.095, 4.898, 5.513}, at = {209.928, 2.442, 630.775}},
		{part = "licht_warm", mid = {0, 0.182, 0}, size = {7.127, 0.208, 7.088}, at = {210, 0.182, 630}, licht = "ffb84d"},
	},
	verteiler = {
		{part = "haupt", mid = {0, 3.045, 0}, size = {5.796, 6.091, 5.721}, at = {280, 3.045, 630}},
		{part = "licht_cyan", mid = {0, 3.8, 0}, size = {5.236, 4.873, 5.236}, at = {280, 3.8, 630}, licht = "5ef2ff"},
	},
	walzwerk = {
		{part = "haupt", mid = {0, 3.855, 0}, size = {7.185, 7.709, 6.14}, at = {350, 3.855, 630}},
		{part = "licht_signal", mid = {0, 0.455, 0}, size = {4.945, 0.218, 4.945}, at = {350, 0.455, 630}, licht = "8a48dc"},
		{part = "licht_warm", mid = {0, 4.529, 0.26}, size = {6.291, 5.276, 5.537}, at = {350, 4.529, 630.26}, licht = "ffb84d"},
		{part = "licht_orange", mid = {0, 6.545, -2.073}, size = {6.255, 0.425, 0.829}, at = {350, 6.545, 627.927}, licht = "ff7a2e"},
	},
	walzwerk_dreh = {
		{part = "haupt", mid = {0, 0, 0}, size = {3.491, 1.629, 1.629}, at = {420, 0, 630}},
	},
	windrad = {
		{part = "haupt", mid = {0, 9.134, 0}, size = {6.244, 18.268, 6.14}, at = {490, 9.134, 630}},
		{part = "licht_signal", mid = {0, 0.455, 0}, size = {4.945, 0.218, 4.945}, at = {490, 0.455, 630}, licht = "8a48dc"},
		{part = "licht_warm", mid = {0, 1.982, 0}, size = {5.018, 0.145, 5.018}, at = {490, 1.982, 630}, licht = "ffb84d"},
		{part = "licht_cyan", mid = {0, 8.167, 0}, size = {4.364, 9.971, 1.455}, at = {490, 8.167, 630}, licht = "5ef2ff"},
		{part = "licht_red", mid = {0, 17.527, 0}, size = {0.277, 0.291, 0.291}, at = {490, 17.527, 630}, licht = "d83c3c"},
	},
	windrad_dreh = {
		{part = "haupt", mid = {-0.004, 1.442, 0.273}, size = {10.266, 8.898, 0.909}, at = {559.996, 1.442, 630.273}},
		{part = "licht_cyan", mid = {0, 1.455, 0.182}, size = {10.273, 8.913, 0.218}, at = {560, 1.455, 630.182}, licht = "5ef2ff"},
	},
	zaun = {
		{part = "haupt", mid = {1.219, 1.309, 0}, size = {3.234, 4.982, 0.795}, at = {631.219, 1.309, 630}},
	},
	zentrale = {
		{part = "haupt", mid = {0.099, 6.732, 0}, size = {17.053, 13.464, 16.732}, at = {0.099, 6.732, 700}},
		{part = "licht_signal", mid = {0, 3.6, 0}, size = {8.918, 0.638, 8.918}, at = {0, 3.6, 700}, licht = "8a48dc"},
		{part = "licht_warm", mid = {0, 6.486, 0}, size = {16.587, 6.282, 16.554}, at = {0, 6.486, 700}, licht = "ffb84d"},
		{part = "glas", mid = {0, 11.116, 0}, size = {6.691, 3.178, 6.691}, at = {0, 11.116, 700}, glas = true},
		{part = "licht_cyan", mid = {0, 10.364, 0}, size = {3.35, 1.551, 3.148}, at = {0, 10.364, 700}, licht = "5ef2ff"},
		{part = "licht_red", mid = {-3.636, 13.636, -2.909}, size = {0.655, 0.655, 0.655}, at = {-3.636, 13.636, 697.091}, licht = "d83c3c"},
		{part = "licht_orange", mid = {-4.26, 3.095, 0}, size = {0.983, 1.859, 9.649}, at = {-4.26, 3.095, 700}, licht = "ff7a2e"},
	},
	ziegelpresse = {
		{part = "haupt", mid = {-0.164, 4.473, 0}, size = {10.291, 10.4, 6.255}, at = {69.836, 4.473, 700}},
		{part = "licht_green", mid = {-3.455, 2.545, 2.764}, size = {0.346, 0.364, 0.364}, at = {66.545, 2.545, 702.764}, licht = "46d07f"},
	},
	zusammen = {
		{part = "haupt", mid = {0, 3.045, 0}, size = {5.796, 6.091, 5.721}, at = {140, 3.045, 700}},
		{part = "licht_green", mid = {0, 3.9, 0}, size = {5.236, 5.073, 5.236}, at = {140, 3.9, 700}, licht = "46d07f"},
	},
	-- Fassung 4: zweiter Import (NUR2=1 python3 blender/bauen.py ...)
	autospaten = {
		{part = "haupt", mid = {0, 0.582, 0}, size = {3.396, 5.818, 1.622}, at = {0, 0.582, 0}},
		{part = "licht_warm", mid = {0, 0.67, 0.224}, size = {3.059, 6.048, 0.964}, at = {0, 0.67, 0.224}, licht = "ffb84d"},
		{part = "licht_orange", mid = {0, 1.186, 0}, size = {3.036, 0.518, 0.266}, at = {0, 1.186, 0}, licht = "ff7a2e"},
	},
	detektor = {
		{part = "haupt", mid = {0, 0.474, 0.498}, size = {2.4, 4.64, 4.154}, at = {70, 0.474, 0.498}},
		{part = "licht_green", mid = {0, 0.375, 0.783}, size = {1.455, 4.233, 2.642}, at = {70, 0.375, 0.783}, licht = "46d07f"},
	},
	drohne = {
		{part = "haupt", mid = {0, 1.145, 0}, size = {4.556, 3.745, 4.542}, at = {140, 1.145, 0}},
		{part = "licht_warm", mid = {0, 1.6, 0}, size = {3.391, 0.652, 3.402}, at = {140, 1.6, 0}, licht = "ffb84d"},
		{part = "glas", mid = {0, 2.618, 0}, size = {1.745, 1.309, 1.745}, at = {140, 2.618, 0}, glas = true},
		{part = "licht_cyan", mid = {0, 2.063, 1.59}, size = {0.631, 0.376, 0.147}, at = {140, 2.063, 1.59}, licht = "5ef2ff"},
	},
	laser = {
		{part = "haupt", mid = {0, 0.624, 0}, size = {1.016, 3.29, 0.922}, at = {210, 0.624, 0}},
		{part = "licht_green", mid = {0, 1.289, -0.084}, size = {0.832, 2.066, 0.993}, at = {210, 1.289, -0.084}, licht = "46d07f"},
		{part = "glas", mid = {0, 0.357, -0.449}, size = {0.459, 0.571, 0.528}, at = {210, 0.357, -0.449}, glas = true},
	},
	magnet = {
		{part = "haupt", mid = {0, 0.31, 0}, size = {3.424, 3.53, 0.931}, at = {280, 0.31, 0}},
		{part = "licht_cyan", mid = {0, -2.121, 0}, size = {3.127, 1.332, 0.655}, at = {280, -2.121, 0}, licht = "5ef2ff"},
	},
	schatztruhe = {
		{part = "haupt", mid = {0, 1.936, 0.114}, size = {5.084, 3.764, 3.59}, at = {350, 1.936, 0.114}},
		{part = "licht_diamond", mid = {0, 3.673, 0}, size = {0.346, 0.364, 0.364}, at = {350, 3.673, 0}, licht = "8fe6ff"},
	},
	schatztruhe_auf = {
		{part = "haupt", mid = {0, 2.9, -0.816}, size = {5.084, 5.692, 5.152}, at = {420, 2.9, -0.816}},
		{part = "licht_diamond", mid = {-0.432, 3.126, -1.37}, size = {2.452, 1.187, 4.093}, at = {419.568, 3.126, -1.37}, licht = "8fe6ff"},
		{part = "licht_warm", mid = {0, 2.182, 0}, size = {4.218, 0.145, 2.618}, at = {420, 2.182, 0}, licht = "ffb84d"},
	},
	sternenspaten = {
		{part = "haupt", mid = {0, 0.639, 0}, size = {1.134, 4.878, 0.459}, at = {490, 0.639, 0}},
		{part = "licht_cyan", mid = {-0.001, 2.298, 0}, size = {1.207, 1.6, 0.567}, at = {489.999, 2.298, 0}, licht = "5ef2ff"},
		{part = "licht_warm", mid = {0, 2.294, 0.054}, size = {0.514, 0.488, 0.162}, at = {490, 2.294, 0.054}, licht = "ffb84d"},
	},
	superboeller = {
		{part = "haupt", mid = {-0, 0.12, 0}, size = {1.594, 2.298, 1.048}, at = {560, 0.12, 0}},
		{part = "licht_gold", mid = {0, 0.034, 0.472}, size = {0.668, 0.635, 0.162}, at = {560, 0.034, 0.472}, licht = "ffc83c"},
		{part = "licht_warm", mid = {0.189, -1.107, 0.054}, size = {0.231, 0.243, 0.243}, at = {560.189, -1.107, 0.054}, licht = "ffb84d"},
	},
	titan = {
		{part = "haupt", mid = {0, 18.653, -1.164}, size = {26.082, 36.179, 15.491}, at = {630, 18.653, -1.164}},
		{part = "licht_warm", mid = {0, 19.293, -2.74}, size = {22.648, 35.159, 8.687}, at = {630, 19.293, -2.74}, licht = "ffb84d"},
		{part = "licht_cyan", mid = {0, 19.181, 2.898}, size = {10.327, 21.274, 7.251}, at = {630, 19.181, 2.898}, licht = "5ef2ff"},
		{part = "licht_signal", mid = {0, 27.127, 0}, size = {9.673, 0.441, 9.673}, at = {630, 27.127, 0}, licht = "8a48dc"},
		{part = "glas", mid = {0, 30.364, 0}, size = {8.436, 6.327, 8.436}, at = {630, 30.364, 0}, glas = true},
		{part = "licht_pink", mid = {0, 36.909, -1.273}, size = {12.681, 0.945, 0.945}, at = {630, 36.909, -1.273}, licht = "ff7ad9"},
	},
	titan_arm = {
		{part = "haupt", mid = {0, -6.688, 5.234}, size = {28.8, 17.884, 14.977}, at = {0, -6.688, 75.234}},
	},
}

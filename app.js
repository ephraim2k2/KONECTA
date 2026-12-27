'use strict';

(() => {
  const ABUJA_COORDS = {
    'Wuse II — Aminu Kano Crescent': { x: 270, y: 128 },
    'Transcorp Hilton, Maitama': { x: 390, y: 95 },
    'Nnamdi Azikiwe International Airport (ABV)': { x: 85, y: 270 },
    'Central Business District (CBD)': { x: 305, y: 175 },
    'Jabi Lake Mall': { x: 185, y: 132 },
    'Asokoro — Yakubu Gowon Crescent': { x: 465, y: 192 },
    'Garki Area 11': { x: 355, y: 230 },
    'Gwarinpa 1st Avenue': { x: 135, y: 68 },
    'Utako District': { x: 210, y: 140 },
    'Lugbe — Airport Road': { x: 155, y: 245 },
  };

  const NEARBY_DRIVERS = [
    { name: 'Musa Ibrahim', car: 'Toyota Corolla', tier: 'economy', plate: 'ABJ-482-KW', rating: '4.92', eta: 3, x: 245, y: 148 },
    { name: 'Chinedu Okafor', car: 'Toyota Camry', tier: 'comfort', plate: 'ABJ-910-MT', rating: '4.88', eta: 4, x: 310, y: 112 },
    { name: 'Sadiq Danjuma', car: 'Toyota Prado SUV', tier: 'suv', plate: 'ABJ-204-AS', rating: '4.96', eta: 6, x: 350, y: 160 },
    { name: 'Grace Yakubu', car: 'Lexus ES 350', tier: 'premium', plate: 'ABJ-731-WS', rating: '4.94', eta: 5, x: 215, y: 118 },
  ];

  const STAY_LISTINGS = [
    {
      id: 'hilton-maitama',
      category: 'hotels',
      categoryLabel: 'Hotel',
      name: 'Transcorp Hilton Abuja',
      district: 'Maitama',
      rating: '4.8 ★',
      price: 285000,
      unit: '/ night',
      desc: '5-star landmark with diplomatic security, pool, and conference suites.',
    },
    {
      id: 'fraser-cbd',
      category: 'hotels',
      categoryLabel: 'Hotel',
      name: 'Fraser Suites Abuja',
      district: 'CBD',
      rating: '4.9 ★',
      price: 245000,
      unit: '/ night',
      desc: 'Serviced luxury suites in Central Business District for corporate stays.',
    },
    {
      id: 'wells-asokoro',
      category: 'hotels',
      categoryLabel: 'Hotel',
      name: 'Wells Carlton Hotel & Apartments',
      district: 'Asokoro',
      rating: '4.7 ★',
      price: 195000,
      unit: '/ night',
      desc: 'Boutique hospitality with rooftop dining and spa in serene Asokoro.',
    },
    {
      id: 'wuse-loft',
      category: 'shortlets',
      categoryLabel: 'Short-let',
      name: 'Aminu Kano Executive 2-Bed Loft',
      district: 'Wuse II',
      rating: '4.8 ★',
      price: 95000,
      unit: '/ night',
      desc: '24/7 power, fiber Wi-Fi, smart access, and housekeeping.',
    },
    {
      id: 'jabi-studio',
      category: 'shortlets',
      categoryLabel: 'Short-let',
      name: 'Jabi Lakefront Serviced Residence',
      district: 'Jabi',
      rating: '4.7 ★',
      price: 78000,
      unit: '/ night',
      desc: 'Furnished waterfront apartment 4 mins from Jabi Lake Mall.',
    },
    {
      id: 'nkoyo-cbd',
      category: 'restaurants',
      categoryLabel: 'Restaurant',
      name: 'Nkoyo Contemporary Nigerian',
      district: 'CBD',
      rating: '4.8 ★',
      price: 25000,
      unit: 'avg / guest',
      desc: 'Refined Nigerian & West African dishes inside Ceddi Plaza.',
    },
    {
      id: 'blucabana-lifecamp',
      category: 'restaurants',
      categoryLabel: 'Restaurant',
      name: 'BluCabana Restaurant & Cafe',
      district: 'Lifecamp',
      rating: '4.7 ★',
      price: 22000,
      unit: 'avg / guest',
      desc: 'Poolside family dining, grill, and weekend brunch favorites.',
    },
    {
      id: 'hustle-wuse',
      category: 'entertainment',
      categoryLabel: 'Lounge & Nightlife',
      name: 'Skyline Lounge & Terrace',
      district: 'Wuse II',
      rating: '4.6 ★',
      price: 35000,
      unit: 'table deposit',
      desc: 'Curated nightlife, live DJ sets, and Ride Abuja safe-return.',
    },
    {
      id: 'abuja-jazz-event',
      category: 'entertainment',
      categoryLabel: 'Event',
      name: 'Abuja Arts, Jazz & Food Night',
      district: 'Maitama',
      rating: '4.9 ★',
      price: 15000,
      unit: '/ pass',
      desc: 'Open-air cultural evening at Millennium Park Pavilion.',
    },
  ];

  const PACKAGES = [
    {
      id: 'individual',
      name: 'Individual Shield',
      audience: 'Personal commuters & residents',
      monthly: 4500,
      features: [
        '24/7 SOS monitoring desk & GPS escalation',
        '24h / 48h responder location link',
        'Silent SOS & 4-digit PIN cancellation',
        'Priority Ride Abuja support',
      ],
    },
    {
      id: 'family',
      name: 'Family Shield',
      audience: 'Households (up to 5 members)',
      monthly: 12000,
      features: [
        'Covers up to 5 family members',
        'Automatic family contact live alerts',
        'Consent-based emergency audio safeguard',
        '5% savings on Stay Abuja short-lets',
      ],
    },
    {
      id: 'corporate',
      name: 'Corporate & Organization',
      audience: 'Companies, NGOs & diplomatic teams',
      monthly: 45000,
      features: [
        'Staff SOS escalation & duty-of-care console',
        'Consolidated ride invoicing & cost centers',
        'ABV airport VIP transfer coordination',
        'Corporate hotel & short-let rates',
      ],
    },
  ];

  const TIER_RATES = {
    economy: { label: 'Economy', base: 1400, perKm: 300 },
    comfort: { label: 'Comfort', base: 1900, perKm: 430 },
    premium: { label: 'Premium', base: 3200, perKm: 650 },
    suv: { label: 'SUV', base: 4500, perKm: 860 },
  };

  const state = {
    activeView: 'home',
    accountMode: 'individual',
    activePlan: 'individual',
    billingCycle: 'monthly',
    stayCategory: 'all',
    stayQuery: '',
    stayDistrict: 'all',
    sosSettings: {
      silent: false,
      audioConsent: true,
      shareDuration: '24',
      pin: '1234',
    },
    contacts: [
      { id: 1, name: 'Fatima Danladi', phone: '+234 803 412 8890', role: 'Spouse' },
      { id: 2, name: 'Tunde Adeyemi', phone: '+234 809 771 2201', role: 'Trusted Contact' },
    ],
    bookings: [],
    activeTrip: null,
    activeBookingListing: null,
    sosTimerId: null,
    sosCountdown: 5,
  };

  const formatNGN = (amount) => `₦${Number(amount).toLocaleString('en-NG')}`;

  let toastTimerId = null;
  const showToast = (msg) => {
    const toast = document.getElementById('app-toast');
    if (!toast || !msg) return;
    toast.textContent = msg;
    toast.classList.add('is-visible');
    clearTimeout(toastTimerId);
    toastTimerId = setTimeout(() => {
      toast.classList.remove('is-visible');
    }, 2600);
  };

  const announce = (msg) => {
    const region = document.getElementById('live-status');
    if (region) region.textContent = msg;
    showToast(msg);
  };

  const updateStatusClock = () => {
    const el = document.getElementById('status-bar-time');
    if (!el) return;
    el.textContent = new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', hour12: false });
  };

  // ---------- Top-layer animated dialog exit fallback (from Modern Web Guidance) ----------
  let supportsDisplayTransition;
  const canTransitionDisplay = () => {
    if (supportsDisplayTransition !== undefined) return supportsDisplayTransition;
    if (!window.CSS?.supports?.('transition-behavior', 'allow-discrete') || !document.body) {
      return false;
    }
    const probe = document.createElement('div');
    probe.style.cssText = 'transition: display 1s allow-discrete !important; display: block;';
    document.body.appendChild(probe);
    getComputedStyle(probe).display;
    probe.style.display = 'none';
    supportsDisplayTransition = getComputedStyle(probe).display === 'block';
    probe.remove();
    return supportsDisplayTransition;
  };

  const supportsTopLayerExit = () => window.CSS?.supports?.('overlay', 'auto') && canTransitionDisplay();

  const closeTopLayer = async (dialog, returnVal = '') => {
    if (!dialog.open) return;
    if (!supportsTopLayerExit()) {
      dialog.setAttribute('data-closing', '');
      const animations = dialog.getAnimations({ subtree: true });
      if (animations.length > 0) {
        await Promise.race([
          Promise.allSettled(animations.map((a) => a.finished)),
          new Promise((r) => setTimeout(r, 400)),
        ]);
      }
      if (!dialog.hasAttribute('data-closing')) return;
      dialog.removeAttribute('data-closing');
    }
    dialog.close(returnVal);
  };

  // ---------- Coordinates & Distance ----------
  const getCoordsForPlace = (text) => {
    if (ABUJA_COORDS[text]) return ABUJA_COORDS[text];
    const lower = (text || '').toLowerCase();
    for (const [name, coords] of Object.entries(ABUJA_COORDS)) {
      if (lower && name.toLowerCase().includes(lower.split(' ')[0])) {
        return coords;
      }
    }
    return { x: 330, y: 155 };
  };

  const computeDistanceKm = (pickup, dest) => {
    const p = getCoordsForPlace(pickup);
    const d = getCoordsForPlace(dest);
    const pxDist = Math.hypot(d.x - p.x, d.y - p.y);
    return Math.max(2.4, Math.min(34, Number((pxDist / 16).toFixed(1))));
  };

  // ---------- Navigation & Account UI ----------
  const viewTitles = {
    home: 'Home | KONECTA',
    ride: 'Ride Abuja | KONECTA',
    sos: 'Emergency SOS | KONECTA',
    stay: 'Stay Abuja | KONECTA',
    plans: 'Plans & Roadmap | KONECTA',
    profile: 'Profile & Settings | KONECTA',
  };

  const switchView = (targetView) => {
    if (!viewTitles[targetView]) return;
    state.activeView = targetView;

    document.querySelectorAll('.app-view').forEach((section) => {
      const isMatch = section.id === `view-${targetView}`;
      section.hidden = !isMatch;
      section.classList.toggle('is-active', isMatch);
    });

    document.querySelectorAll('.mobile-tab').forEach((btn) => {
      const active = btn.dataset.viewTarget === targetView;
      btn.classList.toggle('is-active', active);
      if (active) {
        btn.setAttribute('aria-current', 'page');
      } else {
        btn.removeAttribute('aria-current');
      }
    });

    const mainEl = document.getElementById('main-content');
    if (mainEl) mainEl.scrollTop = 0;
    window.scrollTo({ top: 0, behavior: 'auto' });

    document.title = viewTitles[targetView];
    const heading = document.querySelector(`#view-${targetView} h1`);
    if (heading) {
      heading.setAttribute('tabindex', '-1');
      heading.focus({ preventScroll: true });
    }
  };

  const syncAccountUI = () => {
    const modeLabels = {
      individual: { short: 'Individual', ride: 'Individual' },
      family: { short: 'Family (5)', ride: 'Family' },
      corporate: { short: 'Corporate', ride: 'Corporate' },
    };

    const info = modeLabels[state.accountMode];
    document.getElementById('header-account-pill').textContent = info.short;
    document.getElementById('ride-account-label').textContent = info.ride;
    const profileTierChip = document.getElementById('profile-tier-chip');
    if (profileTierChip) profileTierChip.textContent = info.short;

    const corpPayOption = document.getElementById('corp-pay-option');
    corpPayOption.hidden = state.accountMode !== 'corporate';

    const activePkg = PACKAGES.find((p) => p.id === state.activePlan) || PACKAGES[0];
    document.getElementById('home-sos-member-pill').textContent = `${activePkg.name} Active`;
    document.getElementById('sos-tier-status').textContent = activePkg.name;
    document.getElementById('sos-subscription-label').textContent = `Active (${activePkg.name} · ${state.billingCycle})`;

    document.querySelectorAll('.sheet-option-btn').forEach((btn) => {
      btn.classList.toggle('is-active', btn.dataset.accountMode === state.accountMode);
    });
  };

  // ---------- Home Featured Carousel ----------
  const renderFeaturedCarousel = () => {
    const wrap = document.getElementById('home-featured-carousel');
    wrap.textContent = '';

    const picks = [
      STAY_LISTINGS[0],
      STAY_LISTINGS[3],
      STAY_LISTINGS[5],
      STAY_LISTINGS[8],
    ];

    picks.forEach((item) => {
      const slide = document.createElement('article');
      slide.className = 'featured-slide';

      const top = document.createElement('div');
      top.className = 'stay-card-top';
      const pill = document.createElement('span');
      pill.className = 'stay-cat-pill';
      pill.textContent = `${item.categoryLabel} · ${item.district}`;
      const rating = document.createElement('span');
      rating.className = 'stay-rating';
      rating.textContent = item.rating;
      top.append(pill, rating);

      const h3 = document.createElement('h3');
      h3.textContent = item.name;
      const desc = document.createElement('p');
      desc.className = 'stay-desc';
      desc.textContent = item.desc;

      const footer = document.createElement('div');
      footer.className = 'stay-card-footer';
      const price = document.createElement('span');
      price.className = 'stay-price';
      price.textContent = `${formatNGN(item.price)} ${item.unit}`;
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'btn btn-secondary btn-sm';
      btn.textContent = 'Reserve';
      btn.addEventListener('click', () => openStayBookingModal(item));
      footer.append(price, btn);

      slide.append(top, h3, desc, footer);
      wrap.appendChild(slide);
    });
  };

  // ---------- Ride Abuja ----------
  const updateFareAndMap = () => {
    const pickup = document.getElementById('ride-pickup').value.trim();
    const dest = document.getElementById('ride-destination').value.trim();
    const serviceType = document.querySelector('input[name="serviceType"]:checked')?.value || 'ondemand';
    const selectedTier = document.querySelector('input[name="rideClass"]:checked')?.value || 'economy';

    const km = serviceType === 'airport'
      ? Math.max(18.5, computeDistanceKm(pickup, 'Nnamdi Azikiwe International Airport (ABV)'))
      : computeDistanceKm(pickup, dest);
    const mins = Math.max(7, Math.round(km * 2.1));

    Object.entries(TIER_RATES).forEach(([key, cfg]) => {
      const airportFee = serviceType === 'airport' ? 1500 : 0;
      const rawFare = Math.round((cfg.base + cfg.perKm * km + airportFee) / 100) * 100;
      const priceEl = document.querySelector(`[data-tier-price="${key}"]`);
      if (priceEl) priceEl.textContent = formatNGN(rawFare);
      if (key === selectedTier) {
        document.getElementById('estimated-fare-display').textContent = formatNGN(rawFare);
      }
    });

    document.getElementById('estimated-distance-display').textContent = `${km} km · ~${mins} mins`;

    const pCoords = getCoordsForPlace(pickup);
    const dCoords = getCoordsForPlace(serviceType === 'airport' ? 'Nnamdi Azikiwe International Airport (ABV)' : dest);
    document.getElementById('map-pickup-pin').setAttribute('transform', `translate(${pCoords.x}, ${pCoords.y})`);
    document.getElementById('map-dest-pin').setAttribute('transform', `translate(${dCoords.x}, ${dCoords.y})`);
    const midX = (pCoords.x + dCoords.x) / 2;
    const midY = Math.min(pCoords.y, dCoords.y) - 24;
    document.getElementById('map-route-line').setAttribute('d', `M${pCoords.x} ${pCoords.y} Q${midX} ${midY} ${dCoords.x} ${dCoords.y}`);
  };

  const renderNearbyDrivers = () => {
    const list = document.getElementById('nearby-drivers-list');
    list.textContent = '';
    NEARBY_DRIVERS.forEach((d) => {
      const li = document.createElement('li');
      li.className = 'driver-row';

      const left = document.createElement('div');
      const title = document.createElement('strong');
      title.textContent = `${d.name} · ${d.car}`;
      const meta = document.createElement('div');
      meta.className = 'contact-meta';
      meta.textContent = `${d.plate} · ★ ${d.rating} · ${TIER_RATES[d.tier].label}`;
      left.append(title, meta);

      const right = document.createElement('span');
      right.className = 'eta-chip';
      right.textContent = `${d.eta}m`;

      li.append(left, right);
      list.appendChild(li);
    });
  };

  const renderActiveTrip = () => {
    const tripCard = document.getElementById('active-trip-card');
    const driversCard = document.getElementById('nearby-drivers-card');
    const bookingForm = document.getElementById('ride-booking-form');

    if (!state.activeTrip) {
      tripCard.hidden = true;
      driversCard.hidden = false;
      if (bookingForm) bookingForm.hidden = false;
      return;
    }

    tripCard.hidden = false;
    driversCard.hidden = true;
    if (bookingForm) bookingForm.hidden = true;

    const stages = [
      { pill: 'Driver En Route', eta: '4m', progress: 25 },
      { pill: 'Arrived at Pickup', eta: 'Now', progress: 50 },
      { pill: 'On Trip in Abuja', eta: '9m', progress: 75 },
      { pill: 'Trip Completed', eta: 'Done', progress: 100 },
    ];
    const stage = stages[state.activeTrip.stageIndex];
    document.getElementById('trip-phase-pill').textContent = stage.pill;
    document.getElementById('trip-driver-name').textContent = `${state.activeTrip.driver.name} · ${state.activeTrip.driver.car}`;
    document.getElementById('trip-driver-meta').textContent = `${state.activeTrip.driver.plate} · ${state.activeTrip.fare} · ${state.activeTrip.paymentLabel}`;
    document.getElementById('trip-eta-value').textContent = stage.eta;
    document.getElementById('trip-progress-bar').value = stage.progress;
  };

  const animateMapDrivers = () => {
    const pins = document.querySelectorAll('.driver-pin');
    setInterval(() => {
      pins.forEach((pin, idx) => {
        const base = NEARBY_DRIVERS[idx];
        if (!base) return;
        const dx = Math.round((Math.random() - 0.5) * 14);
        const dy = Math.round((Math.random() - 0.5) * 12);
        pin.setAttribute('transform', `translate(${base.x + dx}, ${base.y + dy})`);
      });
    }, 2800);
  };

  // ---------- Activity Feed ----------
  const renderActivityFeed = () => {
    const feed = document.getElementById('home-activity-feed');
    feed.textContent = '';

    const items = [];
    if (state.activeTrip) {
      items.push({
        badge: 'Active Ride',
        title: `${state.activeTrip.pickup} → ${state.activeTrip.destination}`,
        meta: `${state.activeTrip.fare} · ${state.activeTrip.driver.name}`,
      });
    }
    state.bookings.slice(-3).reverse().forEach((b) => {
      items.push({ badge: b.badge, title: b.title, meta: b.meta });
    });

    if (items.length === 0) {
      items.push(
        {
          badge: 'Safety Ready',
          title: `${state.contacts.length} Emergency Contacts Active`,
          meta: `${state.sosSettings.shareDuration}h live GPS window · PIN safeguard on`,
        },
        {
          badge: 'Mobility',
          title: 'Abuja FCT Coverage Active',
          meta: 'Wuse II, Maitama, CBD, Garki, Asokoro & ABV Airport',
        }
      );
    }

    items.forEach((item) => {
      const card = document.createElement('article');
      card.className = 'activity-card';
      const badge = document.createElement('span');
      badge.className = 'activity-badge';
      badge.textContent = item.badge;
      const h3 = document.createElement('h3');
      h3.textContent = item.title;
      h3.style.fontSize = '0.94rem';
      h3.style.margin = '0';
      const p = document.createElement('p');
      p.className = 'contact-meta';
      p.style.margin = '0';
      p.textContent = item.meta;
      card.append(badge, h3, p);
      feed.appendChild(card);
    });

    document.getElementById('stay-booking-count').textContent = `${state.bookings.length} Active`;
  };

  // ---------- Emergency SOS ----------
  const renderContacts = () => {
    const list = document.getElementById('emergency-contacts-list');
    list.textContent = '';

    state.contacts.forEach((contact) => {
      const li = document.createElement('li');
      li.className = 'contact-item';

      const info = document.createElement('div');
      const nameEl = document.createElement('strong');
      nameEl.textContent = contact.name;
      const metaEl = document.createElement('div');
      metaEl.className = 'contact-meta';
      metaEl.textContent = `${contact.role} · ${contact.phone}`;
      info.append(nameEl, metaEl);

      const removeBtn = document.createElement('button');
      removeBtn.type = 'button';
      removeBtn.className = 'btn btn-ghost btn-sm';
      removeBtn.textContent = 'Remove';
      removeBtn.setAttribute('aria-label', `Remove ${contact.name}`);
      removeBtn.addEventListener('click', () => {
        state.contacts = state.contacts.filter((c) => c.id !== contact.id);
        renderContacts();
        renderActivityFeed();
        announce(`Removed ${contact.name} from emergency contacts.`);
      });

      li.append(info, removeBtn);
      list.appendChild(li);
    });
  };

  const resetSosTimelineUI = () => {
    document.getElementById('sos-window-label').textContent = `${state.sosSettings.shareDuration}h`;
    document.getElementById('sos-demo-pin-hint').textContent = state.sosSettings.pin;
    document.getElementById('sos-modal-mode-tag').textContent = state.sosSettings.silent
      ? 'SILENT SOS MODE · NO AUDIO ALARM'
      : 'EMERGENCY PROTOCOL · DEMO';

    const contactsRow = document.getElementById('esc-contacts');
    const deskRow = document.getElementById('esc-desk');
    const partnerRow = document.getElementById('esc-partner');
    contactsRow.classList.remove('is-done');
    deskRow.classList.remove('is-done');
    partnerRow.classList.remove('is-done');
    contactsRow.querySelector('.esc-state').textContent = 'Queued';
    deskRow.querySelector('.esc-state').textContent = 'Queued';
    const partnerState = partnerRow.querySelector('.esc-state');
    partnerState.textContent = 'Not yet acknowledged';
    partnerState.classList.add('esc-pending');

    document.getElementById('sos-updates-log').textContent = '';
    document.getElementById('sos-pin-verify').value = '';
    const errEl = document.getElementById('sos-pin-error');
    errEl.hidden = true;
    errEl.textContent = '';
  };

  const openSosDialog = () => {
    const dialog = document.getElementById('sos-dialog');
    clearInterval(state.sosTimerId);
    resetSosTimelineUI();

    state.sosCountdown = 5;
    const countEl = document.getElementById('sos-countdown-num');
    countEl.textContent = String(state.sosCountdown);

    dialog.showModal();

    state.sosTimerId = setInterval(() => {
      state.sosCountdown -= 1;
      if (state.sosCountdown > 0) {
        countEl.textContent = String(state.sosCountdown);
      } else {
        clearInterval(state.sosTimerId);
        countEl.textContent = '0';
        const contactsRow = document.getElementById('esc-contacts');
        const deskRow = document.getElementById('esc-desk');
        contactsRow.classList.add('is-done');
        contactsRow.querySelector('.esc-state').textContent = `Notified (${state.contacts.length})`;
        deskRow.classList.add('is-done');
        deskRow.querySelector('.esc-state').textContent = 'Incident #ABJ-SOS-204';
        announce('Emergency contacts and 24/7 monitoring desk notified. Partner acknowledgment pending.');
      }
    }, 1000);
  };

  // ---------- Stay Abuja ----------
  const renderStayListings = () => {
    const grid = document.getElementById('stay-listings-grid');
    grid.textContent = '';

    const q = state.stayQuery.trim().toLowerCase();
    const filtered = STAY_LISTINGS.filter((item) => {
      const catOk = state.stayCategory === 'all' || item.category === state.stayCategory;
      const distOk = state.stayDistrict === 'all' || item.district === state.stayDistrict;
      const qOk =
        !q ||
        item.name.toLowerCase().includes(q) ||
        item.district.toLowerCase().includes(q) ||
        item.desc.toLowerCase().includes(q) ||
        item.categoryLabel.toLowerCase().includes(q);
      return catOk && distOk && qOk;
    });

    if (filtered.length === 0) {
      const empty = document.createElement('p');
      empty.className = 'mobile-card';
      empty.textContent = 'No listings match your filter. Try changing the district or category.';
      grid.appendChild(empty);
      return;
    }

    filtered.forEach((item) => {
      const card = document.createElement('article');
      card.className = 'stay-card';

      const top = document.createElement('div');
      top.className = 'stay-card-top';
      const catPill = document.createElement('span');
      catPill.className = 'stay-cat-pill';
      catPill.textContent = item.categoryLabel;
      const rating = document.createElement('span');
      rating.className = 'stay-rating';
      rating.textContent = item.rating;
      top.append(catPill, rating);

      const h3 = document.createElement('h3');
      h3.textContent = item.name;
      const dist = document.createElement('p');
      dist.className = 'stay-district';
      dist.textContent = `${item.district}, Abuja FCT`;
      const desc = document.createElement('p');
      desc.className = 'stay-desc';
      desc.textContent = item.desc;

      const footer = document.createElement('div');
      footer.className = 'stay-card-footer';
      const price = document.createElement('span');
      price.className = 'stay-price';
      price.textContent = `${formatNGN(item.price)} ${item.unit}`;

      const bookBtn = document.createElement('button');
      bookBtn.type = 'button';
      bookBtn.className = 'btn btn-primary btn-sm';
      bookBtn.textContent = item.category === 'restaurants' ? 'Reserve' : 'Book';
      bookBtn.addEventListener('click', () => openStayBookingModal(item));

      footer.append(price, bookBtn);
      card.append(top, h3, dist, desc, footer);
      grid.appendChild(card);
    });
  };

  const openStayBookingModal = (listing) => {
    state.activeBookingListing = listing;
    document.getElementById('stay-modal-category').textContent = `${listing.categoryLabel} · ${listing.district}`;
    document.getElementById('stay-modal-title').textContent = listing.name;
    document.getElementById('stay-modal-subtitle').textContent = `${formatNGN(listing.price)} ${listing.unit} — ${listing.desc}`;
    document.getElementById('booking-date').value = new Date().toISOString().split('T')[0];
    document.getElementById('booking-airport-addon').checked = false;
    document.getElementById('booking-notes').value = '';
    document.getElementById('stay-booking-dialog').showModal();
  };

  // ---------- Packages ----------
  const renderPackages = () => {
    const grid = document.getElementById('packages-grid');
    grid.textContent = '';

    PACKAGES.forEach((pkg) => {
      const card = document.createElement('article');
      card.className = `package-card${state.activePlan === pkg.id ? ' is-selected' : ''}`;

      const title = document.createElement('h3');
      title.textContent = pkg.name;
      title.style.margin = '0';
      const audience = document.createElement('p');
      audience.className = 'contact-meta';
      audience.style.margin = '0';
      audience.textContent = pkg.audience;

      const priceValue = state.billingCycle === 'yearly' ? Math.round(pkg.monthly * 12 * 0.8) : pkg.monthly;
      const priceEl = document.createElement('div');
      priceEl.className = 'package-price';
      priceEl.textContent = `${formatNGN(priceValue)} / ${state.billingCycle === 'yearly' ? 'yr' : 'mo'}`;

      const ul = document.createElement('ul');
      ul.className = 'package-features';
      pkg.features.forEach((feat) => {
        const li = document.createElement('li');
        li.textContent = feat;
        ul.appendChild(li);
      });

      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = state.activePlan === pkg.id ? 'btn btn-secondary' : 'btn btn-primary';
      btn.textContent = state.activePlan === pkg.id ? 'Active Package' : `Activate ${pkg.name}`;
      btn.addEventListener('click', () => {
        state.activePlan = pkg.id;
        state.accountMode = pkg.id;
        syncAccountUI();
        renderPackages();
        announce(`Switched to ${pkg.name} (${state.billingCycle}).`);
      });

      card.append(title, audience, priceEl, ul, btn);
      grid.appendChild(card);
    });
  };

  // ---------- Dialog Setup & Light Dismiss Fallback ----------
  const setupDialogEnhancements = () => {
    document.querySelectorAll('dialog').forEach((dlg) => {
      dlg.addEventListener('close', () => {
        dlg.returnValue = '';
        if (dlg.id === 'sos-dialog') {
          clearInterval(state.sosTimerId);
        }
      });

      dlg.addEventListener('cancel', (event) => {
        event.preventDefault();
        closeTopLayer(dlg);
      });
    });

    if (!('closedBy' in HTMLDialogElement.prototype)) {
      const outside = (e, dialog) => {
        const r = dialog.getBoundingClientRect();
        return e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom;
      };
      document.querySelectorAll('dialog[closedby="any"]').forEach((dialog) => {
        let pressedOutside = false;
        dialog.addEventListener('pointerdown', (e) => {
          pressedOutside = outside(e, dialog);
        });
        dialog.addEventListener('pointerup', (e) => {
          if (pressedOutside && outside(e, dialog)) closeTopLayer(dialog);
        });
      });
    }
  };

  // ---------- Event Wiring ----------
  const initEvents = () => {
    // Desktop Phone Frame Toggle
    const phoneShell = document.getElementById('phone-shell');
    const toggleFrameBtn = document.getElementById('toggle-frame-btn');
    if (toggleFrameBtn && phoneShell) {
      toggleFrameBtn.addEventListener('click', () => {
        const isPhone = phoneShell.dataset.frame === 'phone';
        phoneShell.dataset.frame = isPhone ? 'full' : 'phone';
        toggleFrameBtn.textContent = isPhone ? 'Phone Frame: Off' : 'Phone Frame: On';
        toggleFrameBtn.setAttribute('aria-pressed', String(!isPhone));
      });
    }

    // View navigation
    document.querySelectorAll('[data-view-target]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const target = btn.dataset.viewTarget;
        if (btn.dataset.ridePreset === 'airport') {
          const airportRadio = document.querySelector('input[name="serviceType"][value="airport"]');
          if (airportRadio) {
            airportRadio.checked = true;
            document.getElementById('ride-destination').value = 'Nnamdi Azikiwe International Airport (ABV)';
            updateFareAndMap();
          }
        }
        switchView(target);
      });
    });

    // Account Bottom Sheet
    const accountSheet = document.getElementById('account-sheet-dialog');
    document.getElementById('open-account-sheet-btn').addEventListener('click', () => accountSheet.showModal());
    document.getElementById('close-account-sheet-btn').addEventListener('click', () => closeTopLayer(accountSheet));
    document.querySelectorAll('[data-account-mode]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.accountMode = btn.dataset.accountMode;
        state.activePlan = btn.dataset.accountMode;
        syncAccountUI();
        renderPackages();
        closeTopLayer(accountSheet);
        announce(`Switched to ${state.accountMode} mode.`);
      });
    });

    // Quick destination chips on Home
    document.querySelectorAll('[data-quick-dest]').forEach((btn) => {
      btn.addEventListener('click', () => {
        document.getElementById('home-destination').value = btn.dataset.quickDest;
      });
    });

    // Home quick ride form
    document.getElementById('home-quick-ride-form').addEventListener('submit', (e) => {
      e.preventDefault();
      const pickup = document.getElementById('home-pickup').value.trim();
      const dest = document.getElementById('home-destination').value.trim();
      if (pickup) document.getElementById('ride-pickup').value = pickup;
      if (dest) document.getElementById('ride-destination').value = dest;
      updateFareAndMap();
      switchView('ride');
    });

    // Home hospitality quick tiles
    document.querySelectorAll('[data-stay-category]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.stayCategory = btn.dataset.stayCategory;
        document.querySelectorAll('[data-stay-filter]').forEach((c) => {
          c.classList.toggle('is-active', c.dataset.stayFilter === state.stayCategory);
        });
        renderStayListings();
        switchView('stay');
      });
    });

    // Ride form
    document.getElementById('ride-pickup').addEventListener('input', updateFareAndMap);
    document.getElementById('ride-destination').addEventListener('input', updateFareAndMap);

    document.querySelectorAll('[data-map-dest]').forEach((el) => {
      el.style.cursor = 'pointer';
      el.addEventListener('click', () => {
        const dest = el.dataset.mapDest;
        document.getElementById('ride-destination').value = dest;
        updateFareAndMap();
        announce(`Destination set to ${dest}`);
      });
    });

    document.getElementById('swap-locations-btn').addEventListener('click', () => {
      const p = document.getElementById('ride-pickup');
      const d = document.getElementById('ride-destination');
      const temp = p.value;
      p.value = d.value;
      d.value = temp;
      updateFareAndMap();
    });

    document.querySelectorAll('input[name="serviceType"]').forEach((radio) => {
      radio.addEventListener('change', () => {
        const val = radio.value;
        document.getElementById('schedule-fields').hidden = val !== 'scheduled';
        document.getElementById('corporate-fields').hidden = val !== 'corporate';
        if (val === 'airport') {
          document.getElementById('ride-destination').value = 'Nnamdi Azikiwe International Airport (ABV)';
        }
        updateFareAndMap();
      });
    });

    document.querySelectorAll('input[name="rideClass"]').forEach((radio) => {
      radio.addEventListener('change', updateFareAndMap);
    });

    document.getElementById('ride-booking-form').addEventListener('submit', (e) => {
      e.preventDefault();
      const pickup = document.getElementById('ride-pickup').value.trim();
      const destination = document.getElementById('ride-destination').value.trim();
      if (!pickup || !destination) return;

      const tier = document.querySelector('input[name="rideClass"]:checked')?.value || 'economy';
      const payVal = document.querySelector('input[name="paymentMethod"]:checked')?.value || 'card';
      const payLabels = {
        card: 'Card',
        digital: 'Transfer / Wallet',
        cash: 'Cash',
        corporate_invoice: 'Corporate Account',
      };
      const driver = NEARBY_DRIVERS.find((d) => d.tier === tier) || NEARBY_DRIVERS[0];
      const fare = document.getElementById('estimated-fare-display').textContent;

      state.activeTrip = {
        pickup,
        destination,
        fare,
        paymentLabel: payLabels[payVal] || 'Card',
        driver,
        stageIndex: 0,
      };
      renderActiveTrip();
      renderActivityFeed();
      document.getElementById('main-content').scrollTop = 0;
      window.scrollTo({ top: 0, behavior: 'smooth' });
      announce(`Ride requested with ${driver.name}. Estimated fare ${fare}.`);
    });

    document.getElementById('advance-trip-btn').addEventListener('click', () => {
      if (!state.activeTrip) return;
      state.activeTrip.stageIndex = Math.min(3, state.activeTrip.stageIndex + 1);
      renderActiveTrip();
      announce('Updated ride stage.');
    });

    const driverChatDialog = document.getElementById('driver-chat-dialog');
    document.getElementById('message-driver-btn').addEventListener('click', () => {
      if (state.activeTrip) {
        document.getElementById('driver-chat-title').textContent = state.activeTrip.driver.name;
      }
      driverChatDialog.showModal();
    });
    document.getElementById('close-driver-chat-btn').addEventListener('click', () => closeTopLayer(driverChatDialog));
    const driverCallDialog = document.getElementById('driver-call-dialog');
    let callTimerId = null;
    let callSeconds = 0;
    const stopCallTimer = () => {
      clearInterval(callTimerId);
      callTimerId = null;
    };
    driverCallDialog.addEventListener('close', stopCallTimer);

    document.getElementById('call-driver-btn').addEventListener('click', () => {
      const driver = state.activeTrip ? state.activeTrip.driver : NEARBY_DRIVERS[0];
      document.getElementById('call-driver-name').textContent = driver.name;
      document.getElementById('call-driver-vehicle').textContent = `${driver.car} · ${driver.plate}`;
      const timerEl = document.getElementById('call-status-timer');
      timerEl.textContent = 'Ringing…';
      document.getElementById('call-mute-btn').setAttribute('aria-pressed', 'false');
      document.getElementById('call-speaker-btn').setAttribute('aria-pressed', 'false');

      stopCallTimer();
      callSeconds = 0;
      driverCallDialog.showModal();
      callTimerId = setInterval(() => {
        callSeconds += 1;
        if (callSeconds < 2) {
          timerEl.textContent = 'Ringing…';
        } else {
          const connected = callSeconds - 1;
          const mins = String(Math.floor(connected / 60)).padStart(2, '0');
          const secs = String(connected % 60).padStart(2, '0');
          timerEl.textContent = `${mins}:${secs}`;
        }
      }, 1000);
    });

    document.getElementById('call-mute-btn').addEventListener('click', (e) => {
      const btn = e.currentTarget;
      const next = btn.getAttribute('aria-pressed') !== 'true';
      btn.setAttribute('aria-pressed', String(next));
      announce(next ? 'Microphone muted' : 'Microphone unmuted');
    });

    document.getElementById('call-speaker-btn').addEventListener('click', (e) => {
      const btn = e.currentTarget;
      const next = btn.getAttribute('aria-pressed') !== 'true';
      btn.setAttribute('aria-pressed', String(next));
      announce(next ? 'Speakerphone on' : 'Speakerphone off');
    });

    document.getElementById('call-switch-chat-btn').addEventListener('click', () => {
      stopCallTimer();
      closeTopLayer(driverCallDialog);
      if (state.activeTrip) {
        document.getElementById('driver-chat-title').textContent = state.activeTrip.driver.name;
      }
      driverChatDialog.showModal();
    });

    document.getElementById('call-end-btn').addEventListener('click', () => {
      stopCallTimer();
      closeTopLayer(driverCallDialog);
      announce('Call ended');
    });

    // Onboarding slides
    const onboardDialog = document.getElementById('onboarding-dialog');
    const onboardSlides = [
      {
        icon: '🚗',
        tag: 'RIDE ABUJA',
        title: 'Move across Abuja with ease',
        body: 'Request Economy, Comfort, Premium, or SUV rides, see vehicles around you, and call or message your driver in-app.',
      },
      {
        icon: '🛡️',
        tag: 'EMERGENCY SOS',
        title: '24/7 safety at your fingertips',
        body: 'Trigger instant GPS escalation, use Silent SOS when speaking is unsafe, and cancel false alarms with your 4-digit PIN.',
      },
      {
        icon: '🏨',
        tag: 'STAY ABUJA',
        title: 'Hotels, short-lets & dining',
        body: 'Discover vetted Abuja hotels, furnished short-lets, restaurants, and lounges—with seamless ABV airport pickup.',
      },
    ];
    let onboardIndex = 0;

    const renderOnboardSlide = () => {
      const isSignup = onboardIndex === onboardSlides.length;
      const stage = document.getElementById('onboard-slide-stage');
      const form = document.getElementById('onboard-signup-form');
      stage.hidden = isSignup;
      form.hidden = !isSignup;

      if (!isSignup) {
        const slide = onboardSlides[onboardIndex];
        document.getElementById('onboard-icon').textContent = slide.icon;
        document.getElementById('onboard-tag').textContent = slide.tag;
        document.getElementById('onboard-title').textContent = slide.title;
        document.getElementById('onboard-body').textContent = slide.body;
      }

      const activePanel = isSignup ? form : stage;
      activePanel.classList.remove('is-animating');
      void activePanel.offsetWidth;
      activePanel.classList.add('is-animating');

      document.getElementById('onboard-next-btn').textContent = isSignup
        ? 'Create Account & Continue'
        : 'Continue';
      document.querySelectorAll('#onboard-dots .onboard-dot').forEach((dot, idx) => {
        dot.classList.toggle('is-active', idx === onboardIndex);
      });
    };

    const finishOnboarding = () => {
      try {
        localStorage.setItem('konecta_onboarded_v1', '1');
      } catch (_) {}
      closeTopLayer(onboardDialog);
    };

    document.getElementById('onboard-skip-btn').addEventListener('click', finishOnboarding);
    document.getElementById('replay-onboarding-btn').addEventListener('click', () => {
      onboardIndex = 0;
      try {
        localStorage.removeItem('konecta_onboarded_v1');
      } catch (_) {}
      renderOnboardSlide();
      onboardDialog.showModal();
    });
    document.getElementById('onboard-next-btn').addEventListener('click', () => {
      if (onboardIndex < onboardSlides.length) {
        onboardIndex += 1;
        renderOnboardSlide();
      } else {
        const signupForm = document.getElementById('onboard-signup-form');
        if (!signupForm.reportValidity()) return;
        const fullName = document.getElementById('signup-name').value.trim();
        const phone = document.getElementById('signup-phone').value.trim();
        const email = document.getElementById('signup-email').value.trim();
        const mode = document.getElementById('signup-mode').value;
        state.accountMode = mode;
        state.activePlan = mode;
        if (fullName) {
          document.getElementById('profile-name-input').value = fullName;
        }
        if (phone) {
          document.getElementById('profile-phone-input').value = phone;
        }
        if (email) {
          document.getElementById('profile-email-input').value = email;
        }
        syncProfileCard();
        syncAccountUI();
        renderPackages();
        finishOnboarding();
        if (fullName) announce(`Welcome to KONECTA, ${fullName.split(' ')[0]}!`);
      }
    });

    // Dark Mode + Profile Controls
    const applyDarkTheme = (isDark) => {
      document.documentElement.dataset.theme = isDark ? 'dark' : 'light';
      const profileToggle = document.getElementById('profile-dark-mode-toggle');
      if (profileToggle) profileToggle.checked = isDark;
      try {
        localStorage.setItem('konecta_dark_v1', isDark ? '1' : '0');
      } catch (_) {}
    };

    const syncProfileCard = () => {
      const name = document.getElementById('profile-name-input').value.trim() || 'Abuja Explorer';
      const phone = document.getElementById('profile-phone-input').value.trim() || '+234 803 000 0000';
      const email = document.getElementById('profile-email-input').value.trim();
      const initials = name
        .split(' ')
        .filter(Boolean)
        .slice(0, 2)
        .map((s) => s[0].toUpperCase())
        .join('') || 'K';
      document.getElementById('profile-avatar-initials').textContent = initials;
      document.getElementById('profile-display-name').textContent = name;
      document.getElementById('profile-display-phone').textContent = phone;
      document.getElementById('profile-display-email').textContent = email;
      const welcomeEl = document.getElementById('home-welcome-name');
      if (welcomeEl) {
        welcomeEl.textContent = name === 'Abuja Explorer' ? '' : `Welcome, ${name.split(' ')[0]}`;
      }
    };

    document.getElementById('profile-dark-mode-toggle').addEventListener('change', (e) => {
      applyDarkTheme(e.target.checked);
    });
    document.getElementById('profile-edit-form').addEventListener('submit', (e) => {
      e.preventDefault();
      syncProfileCard();
      announce('Profile updated');
    });

    try {
      applyDarkTheme(localStorage.getItem('konecta_dark_v1') === '1');
    } catch (_) {}
    syncProfileCard();

    try {
      if (!localStorage.getItem('konecta_onboarded_v1')) {
        renderOnboardSlide();
        onboardDialog.showModal();
      }
    } catch (_) {
      renderOnboardSlide();
      onboardDialog.showModal();
    }
    const appendDriverChat = (text) => {
      const clean = (text || '').trim();
      if (!clean) return;
      const li = document.createElement('li');
      li.textContent = `You: ${clean}`;
      document.getElementById('driver-chat-log').appendChild(li);
    };
    document.getElementById('driver-chat-form').addEventListener('submit', (e) => {
      e.preventDefault();
      const input = document.getElementById('driver-chat-input');
      appendDriverChat(input.value);
      input.value = '';
    });
    document.querySelectorAll('[data-driver-quick-msg]').forEach((btn) => {
      btn.addEventListener('click', () => appendDriverChat(btn.dataset.driverQuickMsg));
    });

    document.getElementById('cancel-ride-btn').addEventListener('click', () => {
      state.activeTrip = null;
      renderActiveTrip();
      renderActivityFeed();
      announce('Ride request cancelled.');
    });

    // Feedback sheet
    const feedbackDialog = document.getElementById('ride-feedback-dialog');
    document.getElementById('rate-driver-btn').addEventListener('click', () => feedbackDialog.showModal());
    document.getElementById('report-ride-btn').addEventListener('click', () => {
      document.getElementById('feedback-issue-type').value = 'Route / Fare Discrepancy';
      feedbackDialog.showModal();
    });
    document.getElementById('close-feedback-dialog-btn').addEventListener('click', () => closeTopLayer(feedbackDialog));
    document.getElementById('cancel-feedback-dialog-btn').addEventListener('click', () => closeTopLayer(feedbackDialog));
    document.getElementById('ride-feedback-form').addEventListener('submit', (e) => {
      e.preventDefault();
      const rating = document.querySelector('input[name="driverRating"]:checked')?.value || '5';
      const issue = document.getElementById('feedback-issue-type').value;
      state.bookings.push({
        badge: 'Ride Feedback',
        title: `Rated ${rating}★ · ${issue}`,
        meta: state.activeTrip ? `Driver: ${state.activeTrip.driver.name}` : 'KONECTA Trip',
      });
      renderActivityFeed();
      closeTopLayer(feedbackDialog);
      announce('Driver rating and feedback recorded.');
    });

    // SOS triggers
    document.getElementById('home-sos-btn').addEventListener('click', openSosDialog);
    document.getElementById('mobile-sos-trigger').addEventListener('click', openSosDialog);
    document.getElementById('sos-page-trigger-btn').addEventListener('click', openSosDialog);

    const homeSilent = document.getElementById('home-silent-sos');
    const settingSilent = document.getElementById('setting-silent-sos');
    homeSilent.addEventListener('change', () => {
      state.sosSettings.silent = homeSilent.checked;
      settingSilent.checked = homeSilent.checked;
    });
    settingSilent.addEventListener('change', () => {
      state.sosSettings.silent = settingSilent.checked;
      homeSilent.checked = settingSilent.checked;
    });

    document.getElementById('sos-settings-form').addEventListener('submit', (e) => {
      e.preventDefault();
      const pinInput = document.getElementById('sos-cancel-pin').value.trim();
      if (!/^\d{4}$/.test(pinInput)) return;
      state.sosSettings.pin = pinInput;
      state.sosSettings.silent = settingSilent.checked;
      state.sosSettings.audioConsent = document.getElementById('setting-audio-consent').checked;
      state.sosSettings.shareDuration = document.querySelector('input[name="shareDuration"]:checked')?.value || '24';
      renderActivityFeed();
      announce('Emergency SOS safety settings saved.');
    });

    document.getElementById('add-contact-form').addEventListener('submit', (e) => {
      e.preventDefault();
      const name = document.getElementById('contact-name').value.trim();
      const phone = document.getElementById('contact-phone').value.trim();
      const role = document.getElementById('contact-role').value.trim();
      if (!name || !phone || !role) return;
      state.contacts.push({ id: Date.now(), name, phone, role });
      e.target.reset();
      renderContacts();
      renderActivityFeed();
      announce(`Added ${name} to emergency contacts.`);
    });

    document.getElementById('simulate-partner-ack-btn').addEventListener('click', () => {
      const partnerRow = document.getElementById('esc-partner');
      partnerRow.classList.add('is-done');
      const partnerState = partnerRow.querySelector('.esc-state');
      partnerState.textContent = 'Acknowledged by FCT Rapid Response';
      partnerState.classList.remove('esc-pending');
      announce('Authorized response partner acknowledged the incident.');
    });

    document.getElementById('send-sos-update-btn').addEventListener('click', () => {
      const input = document.getElementById('sos-responder-update');
      const msg = input.value.trim();
      if (!msg) return;
      const li = document.createElement('li');
      li.textContent = `${new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })} — ${msg}`;
      document.getElementById('sos-updates-log').appendChild(li);
      input.value = '';
      announce('Update sent to responders.');
    });

    document.getElementById('sos-cancel-form').addEventListener('submit', (e) => {
      e.preventDefault();
      const entered = document.getElementById('sos-pin-verify').value.trim();
      const errEl = document.getElementById('sos-pin-error');
      if (entered !== state.sosSettings.pin) {
        errEl.textContent = `Incorrect PIN. Demo PIN is ${state.sosSettings.pin}.`;
        errEl.hidden = false;
        return;
      }
      errEl.hidden = true;
      closeTopLayer(document.getElementById('sos-dialog'), 'cancelled-by-pin');
      announce('SOS alert cancelled with PIN.');
    });

    // Stay Abuja
    document.getElementById('stay-query').addEventListener('input', (e) => {
      state.stayQuery = e.target.value;
      renderStayListings();
    });
    document.getElementById('stay-district').addEventListener('change', (e) => {
      state.stayDistrict = e.target.value;
      renderStayListings();
    });
    document.getElementById('stay-search-form').addEventListener('submit', (e) => {
      e.preventDefault();
      renderStayListings();
    });

    document.querySelectorAll('[data-stay-filter]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.stayCategory = btn.dataset.stayFilter;
        document.querySelectorAll('[data-stay-filter]').forEach((c) => {
          c.classList.toggle('is-active', c === btn);
        });
        renderStayListings();
      });
    });

    const stayDialog = document.getElementById('stay-booking-dialog');
    document.getElementById('close-stay-dialog-btn').addEventListener('click', () => closeTopLayer(stayDialog));
    document.getElementById('cancel-stay-dialog-btn').addEventListener('click', () => closeTopLayer(stayDialog));
    document.getElementById('stay-booking-form').addEventListener('submit', (e) => {
      e.preventDefault();
      if (!state.activeBookingListing) return;
      const date = document.getElementById('booking-date').value;
      const guests = document.getElementById('booking-guests').value;
      const airportPickup = document.getElementById('booking-airport-addon').checked;
      state.bookings.push({
        badge: `Stay · ${state.activeBookingListing.categoryLabel}`,
        title: state.activeBookingListing.name,
        meta: `${date} · ${guests} guests/nights${airportPickup ? ' + ABV Pickup' : ''}`,
      });
      renderActivityFeed();
      closeTopLayer(stayDialog, 'booked');
      announce(`Confirmed reservation for ${state.activeBookingListing.name}.`);
    });

    document.getElementById('concierge-form').addEventListener('submit', (e) => {
      e.preventDefault();
      const service = document.getElementById('concierge-service').value;
      const date = document.getElementById('concierge-date').value;
      const notes = document.getElementById('concierge-notes').value.trim();
      state.bookings.push({
        badge: 'Concierge',
        title: service,
        meta: `${date} · ${notes}`,
      });
      e.target.reset();
      renderActivityFeed();
      announce(`Submitted concierge request for ${service}.`);
    });

    // Billing cycle toggle
    document.querySelectorAll('[data-billing]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.billingCycle = btn.dataset.billing;
        document.querySelectorAll('[data-billing]').forEach((b) => {
          const active = b.dataset.billing === state.billingCycle;
          b.classList.toggle('is-active', active);
          b.setAttribute('aria-pressed', String(active));
        });
        syncAccountUI();
        renderPackages();
      });
    });
  };

  // ---------- Bootstrap ----------
  const today = new Date().toISOString().split('T')[0];
  const rideDate = document.getElementById('ride-date');
  const conciergeDate = document.getElementById('concierge-date');
  if (rideDate) rideDate.value = today;
  if (conciergeDate) conciergeDate.value = today;

  updateStatusClock();
  setInterval(updateStatusClock, 30000);
  setupDialogEnhancements();
  initEvents();
  syncAccountUI();
  renderFeaturedCarousel();
  updateFareAndMap();
  renderNearbyDrivers();
  renderContacts();
  renderStayListings();
  renderPackages();
  renderActivityFeed();
  animateMapDrivers();
})();

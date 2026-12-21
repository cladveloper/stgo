// Santiago Asset Studio: galería estática sobre asset-library/registry.js.
// No guarda metadatos propios: todo sale de window.ASSET_REGISTRY (generado por assetctl.py).
(() => {
	"use strict";

	const REG = window.ASSET_REGISTRY;
	const ROOT = "../../"; // tools/asset-studio/ -> raíz del repo
	const $ = (sel) => document.querySelector(sel);
	const esc = (s) => String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
	const url = (p) => (p ? ROOT + p : null);
	const CATEGORY_LABELS = {
		"buildings": "Edificios", "vehicles": "Vehículos", "characters": "Personajes", "vegetation": "Vegetación",
		"street-furniture": "Mobiliario urbano", "props": "Props", "architecture-details": "Detalles arquitectónicos",
		"materials": "Materiales", "decals": "Decals", "animations": "Animaciones",
	};

	if (!REG) {
		document.body.innerHTML = `<div class="global-issues" style="margin:40px">No se encontró <code>asset-library/registry.js</code>.
			Generarlo con <code>python3 tools/asset_pipeline/assetctl.py registry</code>.</div>`;
		return;
	}

	const byId = Object.fromEntries(REG.assets.map((a) => [a.id, a]));
	const state = { q: "", category: null, status: null, onlyIssues: false };

	// --- Utilidades -------------------------------------------------------------
	const badge = (s) => `<span class="badge ${esc(s)}">${esc(s)}</span>`;
	const fmt = (n) => (n == null ? "—" : Number(n).toLocaleString("es-CL"));
	const dims = (d) => (d ? d.map((v) => Number(v).toFixed(2)).join(" × ") + " m" : "—");
	const issueCount = (a) => ({ e: a.issues.errors.length, w: a.issues.warnings.length });
	const assetLink = (id) => byId[id]
		? `<a class="chip mono" href="#/asset/${esc(id)}">${esc(id)}</a>`
		: `<span class="chip mono" style="border-color:var(--error)">${esc(id)} ⚠</span>`;

	// --- Lista ------------------------------------------------------------------
	function renderMeta() {
		const n = REG.assets.length;
		const errs = REG.assets.reduce((s, a) => s + a.issues.errors.length, 0) + REG.global_issues.length;
		$("#registry-meta").innerHTML = `${n} assets · ${errs ? `<span style="color:var(--error)">${errs} errores</span>` : `<span class="ok">sin errores</span>`}
			<br>registro: ${esc(REG.generated_at)}`;
		if (REG.global_issues.length) {
			const g = $("#global-issues");
			g.hidden = false;
			g.innerHTML = `<strong>Problemas globales</strong><ul>${REG.global_issues.map((i) => `<li>${esc(i)}</li>`).join("")}</ul>`;
		}
	}

	function facet(el, values, key, labels = {}) {
		const counts = {};
		REG.assets.forEach((a) => (counts[a[key]] = (counts[a[key]] || 0) + 1));
		el.innerHTML = [`<li data-v="" class="${state[key] ? "" : "active"}"><span>Todos</span><span>${REG.assets.length}</span></li>`]
			.concat(values.map((v) => `<li data-v="${esc(v)}" class="${state[key] === v ? "active" : ""} ${counts[v] ? "" : "empty"}">
				<span>${esc(labels[v] || v)}</span><span>${counts[v] || 0}</span></li>`)).join("");
		el.querySelectorAll("li").forEach((li) => li.addEventListener("click", () => {
			state[key] = li.dataset.v || null;
			renderList();
		}));
	}

	function matches(a) {
		const q = state.q.trim().toLowerCase();
		const inVariants = (a.variants || []).some((v) => [v.name, v.title, v.description].join(" ").toLowerCase().includes(q));
		if (q && !(a.id.includes(q) || a.name.toLowerCase().includes(q) || (a.tags || []).some((t) => t.toLowerCase().includes(q)) || inVariants)) return false;
		if (state.category && a.category !== state.category) return false;
		if (state.status && a.status !== state.status) return false;
		if (state.onlyIssues && !a.issues.errors.length && !a.issues.warnings.length) return false;
		return true;
	}

	function card(a) {
		const { e, w } = issueCount(a);
		const thumb = a.files.thumbnail || a.files.preview;
		const flag = e ? `<span class="flag err">${e} error${e > 1 ? "es" : ""}</span>` : w ? `<span class="flag warn">${w} aviso${w > 1 ? "s" : ""}</span>` : "";
		return `<a class="card" href="#/asset/${esc(a.id)}">
			<div class="thumb">${thumb ? `<img loading="lazy" src="${esc(url(thumb))}" alt="">` : `<div class="missing">Sin preview</div>`}${flag}</div>
			<div class="body">
				<div class="name">${esc(a.name)}</div>
				<div class="id mono">${esc(a.id)}</div>
				<div class="row">${badge(a.status)}<span>v${esc(a.version)} · ${fmt(a.stats?.triangles)} tris</span></div>
			</div></a>`;
	}

	function renderList() {
		facet($("#categories"), REG.categories, "category", CATEGORY_LABELS);
		facet($("#statuses"), REG.statuses, "status");
		const list = REG.assets.filter(matches);
		$("#result-count").textContent = `${list.length} de ${REG.assets.length} assets`;
		$("#grid").innerHTML = list.map(card).join("") || `<p class="muted">Sin resultados.</p>`;
	}

	// --- Detalle ------------------------------------------------------------------
	function views(a) {
		const out = [];
		if (a.files.preview) out.push({ label: "preview", src: a.files.preview });
		a.files.renders.forEach((r) => out.push({ label: r.split("/").pop().replace(".png", ""), src: r }));
		return out;
	}

	function kv(rows) {
		return `<dl class="kv">${rows.filter(Boolean).map(([k, v]) => `<dt>${esc(k)}</dt><dd>${v}</dd>`).join("")}</dl>`;
	}

	function renderDetail(id) {
		const a = byId[id];
		const el = $("#view-detail");
		if (!a) {
			el.innerHTML = `<a class="back" href="#/">← Volver</a><p>No existe el asset <code>${esc(id)}</code>.</p>`;
			return;
		}
		const s = a.stats || {};
		const v = views(a);
		const gi = s.godot_import;
		const issues = a.issues.errors.map((x) => `<li class="err">${esc(x)}</li>`)
			.concat(a.issues.warnings.map((x) => `<li class="warn">${esc(x)}</li>`)).join("");
		const versionOpts = [`<option value="__current">actual (v${esc(a.version)})</option>`]
			.concat(a.versions.map((x) => `<option value="${esc(x.version)}">v${esc(x.version)} (${esc(x.status || "?")})</option>`)).join("");

		el.innerHTML = `
			<a class="back" href="#/">← Todos los assets</a>
			<div class="detail-head">
				<h1>${esc(a.name)}</h1><code>${esc(a.id)}</code>${badge(a.status)}<span class="muted">v${esc(a.version)}</span>
			</div>
			<div class="detail-grid">
				<div>
					<div class="viewer">
						<div class="main">${v.length ? `<img id="main-view" src="${esc(url(v[0].src))}" alt="">` : `<p class="missing" style="color:var(--error)">Sin preview</p>`}</div>
						${v.length > 1 ? `<div class="strip">${v.map((x, i) => `<button class="${i ? "" : "active"}" data-src="${esc(url(x.src))}">
							<img src="${esc(url(x.src))}" alt=""><span>${esc(x.label)}</span></button>`).join("")}</div>` : ""}
					</div>
					<div class="panel" style="margin-top:16px">
						<h2>Descripción</h2><p style="margin:0">${esc(a.description) || '<span class="muted">—</span>'}</p>
					</div>
					${(a.variants || []).length ? `<div class="panel" style="margin-top:16px"><h2>Variantes (${a.variants.length})</h2>${kv(a.variants.map((x) => {
						const shot = a.files.renders.find((r) => r.split("/").pop().startsWith(`v${String(x.index).padStart(2, "0")}-`));
						return [`${x.index} · ${x.title || x.name}`, `${shot ? `<a href="${esc(url(shot))}">${esc(x.name)}</a>` : `<code>${esc(x.name)}</code>`}
							<span class="muted">${esc(x.description || "")}${x.weapon ? ` · arma: ${esc(x.weapon)}` : ""}${x.ai ? ` · tipo: ${esc(x.ai)}` : ""}</span>`];
					}))}</div>` : ""}
				</div>
				<div>
					<div class="panel"><h2>Estado de validación</h2>
						${issues ? `<ul class="issues">${issues}</ul>` : `<span class="ok">✓ Sin problemas</span>`}
					</div>
					<div class="panel"><h2>Metadatos técnicos</h2>${kv([
						["Categoría", esc(CATEGORY_LABELS[a.category] || a.category)],
						["Versión", `v${esc(a.version)}`],
						["Creado / modificado", `${esc(a.created)} / ${esc(a.modified)}`],
						["Triángulos", fmt(s.triangles)],
						["Superficies", `${fmt(s.surfaces)} <span class="muted">(${fmt(s.mesh_instances)} mallas)</span>`],
						["Dimensiones", dims(s.dimensions)],
						["Colisión", s.collision_bodies != null ? `${s.collision_bodies} cuerpos` : "—"],
						["Material", s.material ? assetLink(s.material) : "—"],
						["Colores", s.colors ? `<div class="swatches">${s.colors.map((c) => `<span class="swatch" title="${esc(c)}" style="background:${esc(c)}"></span>`).join("")}</div>` : "—"],
						s.bones && ["Huesos", `${s.bones.length}: <span class="muted mono">${esc(s.bones.join(", "))}</span>`],
						s.animations && ["Animaciones", `<div class="chips">${s.animations.map((x) => `<span class="chip mono">${esc(x)}</span>`).join("")}</div>`],
						["Modelo", a.files.model ? `<a class="mono" href="${esc(url(a.files.model))}" download>${esc(a.files.model.split("/").pop())}</a>
							<span class="muted">${a.glb ? `${fmt(a.glb.bytes)} B · ${a.glb.meshes} mallas · ${a.glb.materials} mat.${a.glb.skins ? ` · ${a.glb.skins} skin` : ""}` : ""}</span>` : '<span class="muted">sin exportación</span>'],
						["Import en Godot", gi ? (gi.ok ? `<span class="ok">✓ válido</span> <span class="muted">${dims(gi.dimensions)}</span>` : `<span style="color:var(--error)">✗ ${esc(JSON.stringify(gi))}</span>`) : "—"],
						["Exportado", s.exported_at ? `${esc(s.exported_at)} <span class="muted">(${esc(s.exporter)})</span>` : "—"],
						["Fuente", a.files.sources.map((f) => `<code>${esc(f)}</code>`).join("<br>")],
						["Documentación", a.files.doc ? `<a href="${esc(url(a.files.doc))}">asset.md</a>` : '<span style="color:var(--error)">falta</span>'],
						["Sistemas", (a.systems || []).map((x) => `<span class="chip">${esc(x)}</span>`).join(" ") || "—"],
					])}</div>
					<div class="panel"><h2>Dependencias</h2>
						${a.dependencies.length ? `<div class="chips">${a.dependencies.map(assetLink).join("")}</div>` : '<span class="muted">Ninguna</span>'}
						<h2 style="margin-top:14px">Usado por (assets)</h2>
						${a.used_by.length ? `<div class="chips">${a.used_by.map(assetLink).join("")}</div>` : '<span class="muted">Ninguno</span>'}
					</div>
					<div class="panel"><h2>Referencias en escenas y scripts</h2>
						${a.scene_refs.length ? `<ul class="refs">${a.scene_refs.map((r) => `<li><code>${esc(r.file)}:${r.line}</code>${r.from_asset ? ` <span class="muted">(asset ${esc(r.from_asset)})</span>` : ""}</li>`).join("")}</ul>`
							: '<span class="muted">Sin referencias en código</span>'}
					</div>
					<div class="panel"><h2>Versiones</h2>
						<table class="versions"><tr><th>Versión</th><th>Estado</th><th>Modificado</th><th>Tris</th></tr>
							<tr><td>v${esc(a.version)} <span class="muted">actual</span></td><td>${badge(a.status)}</td><td>${esc(a.modified)}</td><td>${fmt(s.triangles)}</td></tr>
							${a.versions.slice().reverse().map((x) => `<tr><td>v${esc(x.version)}${x.version === a.version ? ' <span class="muted">instantánea</span>' : ""}</td><td>${badge(x.status)}</td><td>${esc(x.modified)}</td><td>${fmt(x.stats?.triangles)}</td></tr>`).join("")}
						</table>
						${a.versions.length ? `<div class="compare-bar">Comparar
							<select id="cmp-a">${versionOpts}</select> con <select id="cmp-b">${versionOpts}</select>
							<button class="btn" id="cmp-go">Comparar</button></div>` : '<p class="muted">Sin versiones archivadas todavía.</p>'}
					</div>
				</div>
			</div>
			<div id="compare" class="compare"></div>`;

		el.querySelectorAll(".strip button").forEach((b) => b.addEventListener("click", () => {
			el.querySelectorAll(".strip button").forEach((x) => x.classList.remove("active"));
			b.classList.add("active");
			$("#main-view").src = b.dataset.src;
		}));
		if (a.versions.length) {
			const last = a.versions[a.versions.length - 1].version;
			$("#cmp-a").value = last;
			$("#cmp-go").addEventListener("click", () => {
				const name = (v) => (v === "__current" ? "actual" : v);
				history.replaceState(null, "", `#/asset/${a.id}/compare/${name($("#cmp-a").value)}/${name($("#cmp-b").value)}`);
				renderCompare(a, $("#cmp-a").value, $("#cmp-b").value);
			});
		}
	}

	function snapshotOf(a, ver) {
		if (ver === "__current") {
			return { label: `v${a.version} (actual)`, preview: a.files.preview, stats: a.stats || {}, manifest: a };
		}
		const x = a.versions.find((v) => v.version === ver);
		if (!x) return { label: `v${ver} (no existe)`, preview: null, stats: {}, manifest: {} };
		return { label: `v${x.version}`, preview: x.preview, stats: x.stats || {}, manifest: x.manifest || {} };
	}

	function renderCompare(a, va, vb) {
		const A = snapshotOf(a, va);
		const B = snapshotOf(a, vb);
		const rows = [
			["Estado", A.manifest.status, B.manifest.status],
			["Modificado", A.manifest.modified, B.manifest.modified],
			["Triángulos", A.stats.triangles, B.stats.triangles],
			["Superficies", A.stats.surfaces, B.stats.surfaces],
			["Dimensiones", dims(A.stats.dimensions), dims(B.stats.dimensions)],
			["Colores", (A.stats.colors || []).join(" "), (B.stats.colors || []).join(" ")],
			["Huesos", (A.stats.bones || []).length || "—", (B.stats.bones || []).length || "—"],
			["Animaciones", (A.stats.animations || []).join(", ") || "—", (B.stats.animations || []).join(", ") || "—"],
			["Dependencias", (A.manifest.dependencies || []).join(", "), (B.manifest.dependencies || []).join(", ")],
			["Descripción", A.manifest.description, B.manifest.description],
		];
		const fig = (S) => `<figure>${S.preview ? `<img src="${esc(url(S.preview))}" alt="">` : `<div class="missing" style="padding:40px;color:var(--error)">Sin preview</div>`}
			<figcaption>${esc(S.label)}</figcaption></figure>`;
		$("#compare").innerHTML = `<div class="panel"><h2>Comparación ${esc(A.label)} ↔ ${esc(B.label)}</h2>
			<div class="compare-grid">${fig(A)}${fig(B)}</div>
			<table class="diff"><tr><th></th><th>${esc(A.label)}</th><th>${esc(B.label)}</th></tr>
			${rows.map(([k, x, y]) => `<tr class="${String(x) !== String(y) ? "changed" : ""}"><th>${esc(k)}</th><td>${esc(x ?? "—")}</td><td>${esc(y ?? "—")}</td></tr>`).join("")}
			</table></div>`;
		$("#compare").scrollIntoView();
	}

	// --- Router -----------------------------------------------------------------
	function route() {
		// #/asset/<id>  ó  #/asset/<id>/compare/<versión-a>/<versión-b> (enlace compartible)
		const m = location.hash.match(/^#\/asset\/([^/]+)(?:\/compare\/([^/]+)\/([^/]+))?$/);
		$("#view-list").hidden = !!m;
		$("#view-detail").hidden = !m;
		if (m) {
			const id = decodeURIComponent(m[1]);
			renderDetail(id);
			window.scrollTo(0, 0);
			if (m[2] && byId[id]) renderCompare(byId[id], m[2] === "actual" ? "__current" : m[2], m[3] === "actual" ? "__current" : m[3]);
		} else {
			renderList();
		}
	}

	$("#search").addEventListener("input", (e) => { state.q = e.target.value; renderList(); });
	$("#only-issues").addEventListener("change", (e) => { state.onlyIssues = e.target.checked; renderList(); });
	window.addEventListener("hashchange", route);
	renderMeta();
	route();
})();

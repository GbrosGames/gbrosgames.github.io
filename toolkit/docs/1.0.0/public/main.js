const releaseRecord = 'release.json'

function siteRoot() {
  const relative = document.querySelector('meta[name="docfx:rel"]')?.getAttribute('content') || './'
  return new URL(relative, window.location.href)
}

function create(tag, className, text) {
  const element = document.createElement(tag)
  if (className) element.className = className
  if (text) element.textContent = text
  return element
}

async function readJson(url) {
  const response = await fetch(url, { cache: 'no-cache' })
  if (!response.ok) throw new Error(`${url} returned ${response.status}`)
  return response.json()
}

function addStylesheet(href) {
  const link = create('link')
  link.rel = 'stylesheet'
  link.href = href
  document.head.append(link)
}

function versionSelect(release, catalog, catalogUrl) {
  const releases = Array.isArray(catalog?.releases) ? catalog.releases : []
  if (releases.length < 2 || !releases.some(entry => entry.slot === release.slot)) return null
  const select = create('select', 'form-select form-select-sm gbros-version-select')
  select.setAttribute('aria-label', 'Documentation version')
  for (const entry of releases) {
    const option = create('option', '', entry.label || entry.version || entry.slot)
    option.value = new URL(entry.path, catalogUrl).href
    option.selected = entry.slot === release.slot
    select.append(option)
  }
  select.addEventListener('change', () => switchVersion(select.value))
  return select
}

// Open the same article in the chosen version when it exists there; otherwise that
// version's landing page. The article path is taken relative to this version's root.
async function switchVersion(destinationRoot) {
  const here = new URL(window.location.href)
  const article = here.pathname.startsWith(siteRoot().pathname)
    ? here.pathname.slice(siteRoot().pathname.length)
    : ''
  if (article) {
    const candidate = new URL(article, destinationRoot)
    try {
      const response = await fetch(candidate, { method: 'HEAD', cache: 'no-cache' })
      if (response.ok) {
        candidate.hash = here.hash
        window.location.assign(candidate.href)
        return
      }
    } catch (error) {
      console.warn('Gbros version switch:', error.message)
    }
  }
  window.location.assign(destinationRoot)
}

async function showRelease() {
  const brand = document.querySelector('header .navbar-brand')
  if (!brand) return
  const root = siteRoot()
  const release = await readJson(new URL(releaseRecord, root))
  brand.href = new URL(release.site.toolkitUrl, root).href
  brand.title = `Back to the ${release.product} page`
  const preview = release.status !== 'release'
  const group = create('div', 'gbros-release')
  const label = create('span', preview ? 'gbros-release-label gbros-preview' : 'gbros-release-label', preview ? 'Local preview' : release.label)
  label.title = release.label
  const slot = create('div', 'gbros-version-slot')
  slot.id = 'gbros-version-slot'
  group.append(label, slot)
  brand.after(group)
  if (release.site.brandStylesheetUrl) addStylesheet(new URL(release.site.brandStylesheetUrl, root).href)
  const catalogUrl = new URL(release.site.versionCatalogUrl, root)
  const select = versionSelect(release, await readJson(catalogUrl), catalogUrl)
  if (!select) return
  slot.append(select)
  label.hidden = !preview
}

export default {
  start() {
    showRelease().catch(error => console.warn('Gbros release header:', error.message))
  }
}

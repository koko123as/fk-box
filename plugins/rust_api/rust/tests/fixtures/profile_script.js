/**
 * A profile extension script written for this test suite. It does the work a
 * real one does — drop subscription notices, canonicalise node tags, group by
 * region, rate and dedicated line, build selector and urltest outbounds and
 * route rules, merge DNS — so the engine is measured against how such scripts
 * are written rather than against a checklist of language features.
 */

const REGIONS = [
  { name: '香港', flag: '🇭🇰', pattern: /🇭🇰|香港|(?<![A-Za-z])HKG?(?![A-Za-z])|hong\s*kong/iu },
  { name: '日本', flag: '🇯🇵', pattern: /🇯🇵|日本|东京|大阪|(?<![A-Za-z])JPN?(?![A-Za-z])|japan/iu },
  {
    name: '美国',
    flag: '🇺🇸',
    pattern: /🇺🇸|美国|洛杉矶|纽约|(?<![A-Za-z])USA?(?![A-Za-z])|united\s*states/iu,
  },
  { name: '新加坡', flag: '🇸🇬', pattern: /🇸🇬|新加坡|狮城|(?<![A-Za-z])SGP?(?![A-Za-z])|singapore/iu },
  { name: '台湾', flag: '🇹🇼', pattern: /🇹🇼|台湾|台北|(?<![A-Za-z])TWN?(?![A-Za-z])|taiwan/iu },
  { name: '韩国', flag: '🇰🇷', pattern: /🇰🇷|韩国|首尔|(?<![A-Za-z])(?:KR|KOR)(?![A-Za-z])|korea/iu },
  { name: '英国', flag: '🇬🇧', pattern: /🇬🇧|英国|伦敦|(?<![A-Za-z])(?:UK|GBR)(?![A-Za-z])|britain/iu },
];

const OTHER = { name: '其他', flag: '🏳️' };

const SERVICES = [
  { name: 'AI', rules: [{ domain_suffix: ['ai.example.com'] }, { domain_keyword: ['inference'] }] },
  {
    name: 'Media',
    rules: [{ domain_suffix: ['media.example.com'] }, { domain_suffix: ['video.example.net'] }],
  },
  { name: 'Social', rules: [{ domain_suffix: ['social.example.com'] }, { ip_cidr: ['198.51.100.0/24'] }] },
  { name: 'Download', rules: [{ domain_suffix: ['dl.example.com'] }, { process_name: ['downloader'] }] },
];

const RULE_SETS = [
  { type: 'local', tag: 'private', format: 'binary', path: 'private.srs' },
  { type: 'local', tag: 'geoip-cn', format: 'binary', path: 'geoip-cn.srs' },
];

// A subscription sells its notices as nodes: expiry, quota, the operator's
// homepage. They resolve to nothing, so they never belong in a group.
const NOTICE = /官网|流量|到期|剩余|订阅|群组|https?:\/\//iu;

// The multiplier a provider bills the node at, written either as a suffix
// ("2x", "×3") or spelled out ("倍率:0.5").
const RATE = /(?:(?<suffix>\d+(?:\.\d+)?)\s*[xX×✕])|(?:倍率[:：]\s*(?<spelled>\d+(?:\.\d+)?))/u;

const PREMIUM = ['IEPL', 'IPLC', '专线'];
const GROUP_TYPES = new Set(['selector', 'urltest']);
const BUILT_IN = new Set(['direct', 'block', 'dns']);

const SELECT = '手动选择';
const AUTO = '自动选择';
const DIRECT = '直连';
const LINE = '专线';
const TEST_URL = 'http://example.com/generate_204';

const DNS_DEFAULTS = { strategy: 'ipv4_only', independent_cache: true };
const DIRECT_DOMAINS = ['example.cn', 'internal'];
const DIRECT_DNS = { type: 'local', tag: 'dns-direct' };

function regionOf(tag) {
  return REGIONS.find((region) => region.pattern.test(tag)) ?? OTHER;
}

function rateOf(tag) {
  const found = tag.match(RATE);
  const value = found?.groups?.suffix ?? found?.groups?.spelled;
  return value === undefined ? 1 : Number(value);
}

function group({ tag, outbounds, type = 'selector', ...extra }) {
  return { type, tag, outbounds, ...extra };
}

function urlTest(tag, outbounds, extra = {}) {
  return group({ tag, outbounds, type: 'urltest', url: TEST_URL, interval: '5m', ...extra });
}

function main(config) {
  if (!Array.isArray(config.outbounds) || config.outbounds.length === 0) {
    throw new Error('profile carries no outbounds');
  }
  if (!config.outbounds.every((outbound) => typeof outbound?.tag === 'string')) {
    throw new Error('every outbound needs a tag');
  }

  const counters = new Map();
  const renamed = new Map();
  const rates = new Map();
  const byRegion = new Map();
  const nodes = [];
  const kept = [];
  const premium = [];

  for (const outbound of config.outbounds) {
    if (GROUP_TYPES.has(outbound.type)) continue;
    if (BUILT_IN.has(outbound.type) || outbound.server === undefined) {
      kept.push(outbound);
      continue;
    }
    if (NOTICE.test(outbound.tag)) continue;

    const region = regionOf(outbound.tag);
    const rate = rateOf(outbound.tag);
    const index = (counters.get(region.name) ?? 0) + 1;
    counters.set(region.name, index);

    const ordinal = String(index).padStart(2, '0');
    const suffix = rate === 1 ? '' : ` | ${rate}x`;
    const tag = `${region.flag} ${region.name} ${ordinal}${suffix}`;

    renamed.set(outbound.tag, tag);
    rates.set(tag, rate);
    if (!byRegion.has(region.name)) byRegion.set(region.name, []);
    byRegion.get(region.name).push(tag);
    if (PREMIUM.some((name) => outbound.tag.toUpperCase().includes(name))) premium.push(tag);
    nodes.push({ ...outbound, tag });
  }

  const tags = nodes.map((node) => node.tag);

  // A chain whose detour was one of the dropped notices would fail to start.
  for (const node of nodes) {
    if (node.detour === undefined) continue;
    const next = renamed.get(node.detour);
    if (next === undefined) {
      delete node.detour;
    } else {
      node.detour = next;
    }
  }

  const regionGroups = [...REGIONS, OTHER]
    .filter((region) => byRegion.has(region.name))
    .map((region) =>
      urlTest(`${region.flag} ${region.name}`, byRegion.get(region.name), { tolerance: 50 }),
    );
  const regionTags = regionGroups.map((item) => item.tag);

  const entryGroups = [
    group({ tag: SELECT, outbounds: [AUTO, ...regionTags, DIRECT, ...tags], default: AUTO }),
    urlTest(AUTO, tags),
  ];

  const serviceGroups = SERVICES.map((service) =>
    group({ tag: service.name, outbounds: [SELECT, AUTO, ...regionTags, DIRECT] }),
  );

  const lineGroups = premium.length > 0 ? [group({ tag: LINE, outbounds: premium })] : [];

  const graded = tags.some((tag) => rates.get(tag) !== 1);
  const rateGroups = !graded
    ? []
    : Object.entries({ 低倍率: (rate) => rate < 1, 高倍率: (rate) => rate > 1 })
        .map(([label, matches]) => [label, tags.filter((tag) => matches(rates.get(tag)))])
        .filter(([, members]) => members.length > 0)
        .map(([label, members]) => group({ tag: label, outbounds: members }));

  const seenRules = new Set();
  const rules = [
    ...(config.route?.rules ?? []).map((rule) =>
      rule.outbound === 'direct' ? { ...rule, outbound: DIRECT } : rule,
    ),
    { rule_set: 'geoip-cn', outbound: DIRECT },
    ...SERVICES.flatMap((service) =>
      service.rules.map((matcher) => ({ ...matcher, outbound: service.name })),
    ),
    { rule_set: 'private', outbound: DIRECT },
  ].filter(({ outbound, ...matcher }) => {
    const key = JSON.stringify(matcher);
    if (seenRules.has(key)) return false;
    seenRules.add(key);
    return true;
  });

  const ruleSets = Object.values(
    Object.fromEntries(
      [...(config.route?.rule_set ?? []), ...RULE_SETS].map((ruleSet) => [ruleSet.tag, ruleSet]),
    ),
  );

  const dns = Object.assign({}, DNS_DEFAULTS, config.dns ?? {}, {
    servers: [...(config.dns?.servers ?? []), DIRECT_DNS],
    rules: [
      ...(config.dns?.rules ?? []),
      { domain_suffix: DIRECT_DOMAINS, server: DIRECT_DNS.tag },
    ],
  });

  console.log(`kept ${tags.length} nodes across ${regionTags.join(', ')}`);

  return {
    ...config,
    dns,
    outbounds: [
      ...entryGroups,
      ...serviceGroups,
      ...lineGroups,
      ...regionGroups,
      ...rateGroups,
      ...nodes,
      ...kept.map((outbound) => (outbound.tag === 'direct' ? { ...outbound, tag: DIRECT } : outbound)),
    ],
    route: { ...config.route, rules, rule_set: ruleSets, final: SELECT },
  };
}

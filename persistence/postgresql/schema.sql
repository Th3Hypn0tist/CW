-- CW PostgreSQL persistence 0.1.0; install into an unused schema.
BEGIN;
CREATE SCHEMA cw;
CREATE TABLE cw.specification_artifacts (
    git_blob_sha text PRIMARY KEY CHECK (git_blob_sha ~ '^[0-9a-f]{40}$'),
    content text NOT NULL CHECK (jsonb_typeof(content::jsonb)='object')
);
CREATE TABLE cw.specification_sets (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reference text COLLATE "C" NOT NULL UNIQUE CHECK(reference<>''),
    manifest jsonb NOT NULL CHECK(jsonb_typeof(manifest)='object'),
    ccf_sha text GENERATED ALWAYS AS (manifest->'ccf'->>'git_blob_sha') STORED NOT NULL
        REFERENCES cw.specification_artifacts(git_blob_sha),
    nodetypes_sha text GENERATED ALWAYS AS (manifest->'nodetypes'->>'git_blob_sha') STORED NOT NULL
        REFERENCES cw.specification_artifacts(git_blob_sha),
    rulesets_sha text GENERATED ALWAYS AS (manifest->'rulesets'->>'git_blob_sha') STORED NOT NULL
        REFERENCES cw.specification_artifacts(git_blob_sha)
);
-- Interned reference tokens, not independent specification authorities.
CREATE TABLE cw.node_types (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ref text COLLATE "C" NOT NULL UNIQUE CHECK(ref<>'')
);
CREATE TABLE cw.property_types (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ref text COLLATE "C" NOT NULL UNIQUE CHECK(ref<>'')
);
CREATE TABLE cw.property_keys (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ref text COLLATE "C" NOT NULL UNIQUE CHECK(ref<>'')
);
CREATE TABLE cw.topology_types (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ref text COLLATE "C" NOT NULL UNIQUE CHECK(ref<>'')
);
CREATE TABLE cw.models (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    specification_set_id bigint NOT NULL REFERENCES cw.specification_sets(id),
    header jsonb NOT NULL CHECK(jsonb_typeof(header)='object'
        AND NOT(header ?| ARRAY['entities','specification_ref'])),
    canonical_id text COLLATE "C" GENERATED ALWAYS AS (header->'identity'->>'id') STORED NOT NULL,
    canonical_version text COLLATE "C" GENERATED ALWAYS AS (header->'identity'->>'version') STORED NOT NULL,
    UNIQUE(canonical_id,canonical_version)
);
CREATE TABLE cw.entities (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_id bigint NOT NULL REFERENCES cw.models(id),
    address text COLLATE "C" NOT NULL CHECK(address<>''),
    node_type_id bigint NOT NULL REFERENCES cw.node_types(id),
    ordinal bigint NOT NULL CHECK(ordinal>=1),
    body jsonb NOT NULL CHECK(jsonb_typeof(body)='object'
        AND NOT(body ?| ARRAY['id','entity_type_ref','properties'])),
    UNIQUE(model_id,address), UNIQUE(model_id,ordinal), UNIQUE(model_id,id)
);
CREATE INDEX entities_by_type ON cw.entities(model_id,node_type_id,id);
CREATE TABLE cw.properties (
    entity_id bigint NOT NULL REFERENCES cw.entities(id),
    property_key_id bigint NOT NULL REFERENCES cw.property_keys(id),
    property_type_id bigint NOT NULL REFERENCES cw.property_types(id),
    ruleset_ref text COLLATE "C" NOT NULL CHECK(ruleset_ref<>''),
    ordinal bigint NOT NULL CHECK(ordinal>=1),
    body jsonb NOT NULL CHECK(jsonb_typeof(body)='object'
        AND NOT(body ?| ARRAY['id','property_type_ref','ruleset_ref','value'])),
    value jsonb NOT NULL,
    is_topology boolean NOT NULL DEFAULT false,
    topology_property_key_id bigint GENERATED ALWAYS AS
        (CASE WHEN is_topology THEN property_key_id END) STORED,
    PRIMARY KEY(entity_id,property_key_id),
    UNIQUE(entity_id,ordinal), UNIQUE(entity_id,property_key_id,is_topology),
    CHECK(NOT is_topology OR (jsonb_typeof(value)='object'
        AND NOT(value ?| ARRAY['link_type_ref','parent_ref','child_ref'])))
);
CREATE INDEX properties_by_type ON cw.properties(property_type_id,entity_id,property_key_id);
-- Normalize the three canonical fields of a complete Link value. They are
-- removed from properties.value, so the topology is not a second authority.
CREATE TABLE cw.topologies (
    model_id bigint NOT NULL,
    entity_id bigint NOT NULL,
    property_key_id bigint NOT NULL,
    topology_type_id bigint NOT NULL REFERENCES cw.topology_types(id),
    parent_ref jsonb NOT NULL,
    child_ref jsonb NOT NULL,
    is_topology boolean GENERATED ALWAYS AS (true) STORED,
    PRIMARY KEY(entity_id,property_key_id),
    FOREIGN KEY(model_id,entity_id) REFERENCES cw.entities(model_id,id),
    FOREIGN KEY(entity_id,property_key_id,is_topology)
        REFERENCES cw.properties(entity_id,property_key_id,is_topology)
);
ALTER TABLE cw.properties ADD CONSTRAINT property_topology_exists
    FOREIGN KEY(entity_id,topology_property_key_id)
    REFERENCES cw.topologies(entity_id,property_key_id) DEFERRABLE INITIALLY DEFERRED;
CREATE INDEX topologies_by_type ON cw.topologies(model_id,topology_type_id,entity_id,property_key_id);
CREATE INDEX topologies_by_parent ON cw.topologies(model_id,parent_ref);
CREATE INDEX topologies_by_child ON cw.topologies(model_id,child_ref);

CREATE FUNCTION cw.is_topology_value(p jsonb)
RETURNS boolean LANGUAGE sql IMMUTABLE SET search_path=pg_catalog,cw AS $$
 SELECT coalesce(p->>'property_type_ref'='link'
    AND jsonb_typeof(p->'value')='object'
    AND jsonb_typeof(p->'value'->'link_type_ref')='string'
    AND p->'value'->>'link_type_ref'<>''
    AND (p->'value') ?& ARRAY['parent_ref','child_ref'],false);
$$;

CREATE FUNCTION cw.export_model(p_model_id bigint)
RETURNS jsonb LANGUAGE sql STABLE SET search_path=pg_catalog,cw AS $$
 SELECT m.header || jsonb_build_object('specification_ref',s.reference,'entities',coalesce((
   SELECT jsonb_agg(e.body || jsonb_build_object('id',e.address,'entity_type_ref',n.ref,
     'properties',coalesce((
       SELECT jsonb_agg(p.body || jsonb_build_object('id',k.ref,'property_type_ref',pt.ref,
         'ruleset_ref',p.ruleset_ref,'value',CASE WHEN p.is_topology THEN p.value ||
           jsonb_build_object('link_type_ref',tt.ref,'parent_ref',t.parent_ref,'child_ref',t.child_ref)
         ELSE p.value END) ORDER BY p.ordinal)
       FROM cw.properties p
       JOIN cw.property_keys k ON k.id=p.property_key_id
       JOIN cw.property_types pt ON pt.id=p.property_type_id
       LEFT JOIN cw.topologies t ON t.entity_id=p.entity_id AND t.property_key_id=p.property_key_id
       LEFT JOIN cw.topology_types tt ON tt.id=t.topology_type_id
       WHERE p.entity_id=e.id),'[]'::jsonb)) ORDER BY e.ordinal)
   FROM cw.entities e JOIN cw.node_types n ON n.id=e.node_type_id
   WHERE e.model_id=m.id),'[]'::jsonb))
 FROM cw.models m JOIN cw.specification_sets s ON s.id=m.specification_set_id
 WHERE m.id=p_model_id;
$$;

-- Structural persistence only. Semantic CW validation and duplicate JSON-key
-- rejection must happen before the JSONB import boundary.
CREATE FUNCTION cw.import_model(doc jsonb)
RETURNS bigint LANGUAGE plpgsql SET search_path=pg_catalog,cw AS $$
DECLARE
 sid bigint;
 mid bigint;
 ent jsonb;
 prop jsonb;
BEGIN
 IF jsonb_typeof(doc) IS DISTINCT FROM 'object'
    OR NOT(doc ?& ARRAY['format','identity','specification_ref','status','purpose',
      'scope','entities','constraints','references','gaps','prose'])
    OR jsonb_typeof(doc->'identity'->'id') IS DISTINCT FROM 'string'
    OR coalesce(doc->'identity'->>'id','')=''
    OR jsonb_typeof(doc->'identity'->'version') IS DISTINCT FROM 'string'
    OR coalesce(doc->'identity'->>'version','')=''
    OR jsonb_typeof(doc->'specification_ref') IS DISTINCT FROM 'string'
    OR jsonb_typeof(doc->'entities') IS DISTINCT FROM 'array'
 THEN RAISE EXCEPTION 'Invalid CW model envelope'; END IF;
 SELECT id INTO sid FROM cw.specification_sets WHERE reference=doc->>'specification_ref';
 IF sid IS NULL THEN RAISE EXCEPTION 'Unknown specification_ref'; END IF;
 FOR ent IN SELECT value FROM jsonb_array_elements(doc->'entities') LOOP
   IF jsonb_typeof(ent) IS DISTINCT FROM 'object'
      OR jsonb_typeof(ent->'id') IS DISTINCT FROM 'string'
      OR coalesce(ent->>'id','')=''
      OR jsonb_typeof(ent->'name') IS DISTINCT FROM 'string'
      OR jsonb_typeof(ent->'entity_type_ref') IS DISTINCT FROM 'string'
      OR coalesce(ent->>'entity_type_ref','')=''
      OR jsonb_typeof(ent->'status') IS DISTINCT FROM 'string'
      OR jsonb_typeof(ent->'properties') IS DISTINCT FROM 'array'
   THEN RAISE EXCEPTION 'Invalid CW Entity'; END IF;
   FOR prop IN SELECT value FROM jsonb_array_elements(ent->'properties') LOOP
     IF jsonb_typeof(prop) IS DISTINCT FROM 'object'
        OR jsonb_typeof(prop->'id') IS DISTINCT FROM 'string'
        OR coalesce(prop->>'id','')=''
        OR jsonb_typeof(prop->'property_type_ref') IS DISTINCT FROM 'string'
        OR coalesce(prop->>'property_type_ref','')=''
        OR jsonb_typeof(prop->'ruleset_ref') IS DISTINCT FROM 'string'
        OR coalesce(prop->>'ruleset_ref','')=''
        OR jsonb_typeof(prop->'status') IS DISTINCT FROM 'string'
        OR NOT(prop ? 'value')
     THEN RAISE EXCEPTION 'Invalid CW Property'; END IF;
   END LOOP;
 END LOOP;
 INSERT INTO cw.models(specification_set_id,header)
 VALUES(sid,doc-ARRAY['entities','specification_ref'])
 ON CONFLICT(canonical_id,canonical_version) DO NOTHING RETURNING id INTO mid;
 IF mid IS NULL THEN
   SELECT id INTO mid FROM cw.models
   WHERE canonical_id=doc->'identity'->>'id' AND canonical_version=doc->'identity'->>'version';
   IF cw.export_model(mid) IS DISTINCT FROM doc
   THEN RAISE EXCEPTION 'Conflicting CW model version'; END IF;
   RETURN mid;
 END IF;
 INSERT INTO cw.node_types(ref)
 SELECT DISTINCT e->>'entity_type_ref' FROM jsonb_array_elements(doc->'entities') x(e)
 ON CONFLICT DO NOTHING;
 INSERT INTO cw.property_types(ref)
 SELECT DISTINCT p->>'property_type_ref' FROM jsonb_array_elements(doc->'entities') x(e)
 CROSS JOIN LATERAL jsonb_array_elements(e->'properties') y(p) ON CONFLICT DO NOTHING;
 INSERT INTO cw.property_keys(ref)
 SELECT DISTINCT p->>'id' FROM jsonb_array_elements(doc->'entities') x(e)
 CROSS JOIN LATERAL jsonb_array_elements(e->'properties') y(p) ON CONFLICT DO NOTHING;
 INSERT INTO cw.topology_types(ref)
 SELECT DISTINCT p->'value'->>'link_type_ref' FROM jsonb_array_elements(doc->'entities') x(e)
 CROSS JOIN LATERAL jsonb_array_elements(e->'properties') y(p)
 WHERE cw.is_topology_value(p) ON CONFLICT DO NOTHING;
 INSERT INTO cw.entities(model_id,address,node_type_id,ordinal,body)
 SELECT mid,e->>'id',n.id,x.pos,e-ARRAY['id','entity_type_ref','properties']
 FROM jsonb_array_elements(doc->'entities') WITH ORDINALITY x(e,pos)
 JOIN cw.node_types n ON n.ref=e->>'entity_type_ref';
 INSERT INTO cw.properties(entity_id,property_key_id,property_type_id,ruleset_ref,ordinal,body,value,is_topology)
 SELECT en.id,k.id,pt.id,p->>'ruleset_ref',y.pos,
   p-ARRAY['id','property_type_ref','ruleset_ref','value'],
   CASE WHEN cw.is_topology_value(p) THEN (p->'value')-ARRAY['link_type_ref','parent_ref','child_ref']
        ELSE p->'value' END,cw.is_topology_value(p)
 FROM jsonb_array_elements(doc->'entities') x(e)
 JOIN cw.entities en ON en.model_id=mid AND en.address=e->>'id'
 CROSS JOIN LATERAL jsonb_array_elements(e->'properties') WITH ORDINALITY y(p,pos)
 JOIN cw.property_keys k ON k.ref=p->>'id'
 JOIN cw.property_types pt ON pt.ref=p->>'property_type_ref';
 INSERT INTO cw.topologies(model_id,entity_id,property_key_id,topology_type_id,parent_ref,child_ref)
 SELECT mid,en.id,k.id,tt.id,p->'value'->'parent_ref',p->'value'->'child_ref'
 FROM jsonb_array_elements(doc->'entities') x(e)
 JOIN cw.entities en ON en.model_id=mid AND en.address=e->>'id'
 CROSS JOIN LATERAL jsonb_array_elements(e->'properties') y(p)
 JOIN cw.property_keys k ON k.ref=p->>'id'
 JOIN cw.topology_types tt ON tt.ref=p->'value'->>'link_type_ref'
 WHERE cw.is_topology_value(p);
 IF cw.export_model(mid) IS DISTINCT FROM doc
 THEN RAISE EXCEPTION 'CW persistence round-trip failed'; END IF;
 RETURN mid;
END;
$$;

-- Navigation candidates, NOT semantic reference resolution. In particular
-- bare local Property IDs are never searched across entities.
CREATE VIEW cw.topology_navigation AS
SELECT t.model_id,t.entity_id AS owner_entity_id,t.property_key_id,
 t.topology_type_id,tt.ref AS selector,
 CASE WHEN left(tt.ref,1)='#' THEN 'canonical_topology_ref' ELSE 'literal_relation' END AS selector_mode,
 CASE WHEN tn.ref='topology_entity' THEN te.id END AS topology_entity_id,
 t.parent_ref,t.child_ref,
 pe.id AS parent_entity_candidate_id,ce.id AS child_entity_candidate_id,
 pp.property_key_id AS parent_property_candidate_id,cp.property_key_id AS child_property_candidate_id
FROM cw.topologies t JOIN cw.topology_types tt ON tt.id=t.topology_type_id
LEFT JOIN cw.entities te ON te.model_id=t.model_id AND left(tt.ref,1)='#' AND te.address=tt.ref
LEFT JOIN cw.node_types tn ON tn.id=te.node_type_id
LEFT JOIN cw.entities pe ON pe.model_id=t.model_id AND pe.address=
 CASE jsonb_typeof(t.parent_ref) WHEN 'string' THEN t.parent_ref#>>'{}'
 WHEN 'object' THEN t.parent_ref->>'entity_ref' END
LEFT JOIN cw.entities ce ON ce.model_id=t.model_id AND ce.address=
 CASE jsonb_typeof(t.child_ref) WHEN 'string' THEN t.child_ref#>>'{}'
 WHEN 'object' THEN t.child_ref->>'entity_ref' END
LEFT JOIN cw.property_keys pk ON jsonb_typeof(t.parent_ref)='object' AND pk.ref=t.parent_ref->>'property_ref'
LEFT JOIN cw.property_keys ck ON jsonb_typeof(t.child_ref)='object' AND ck.ref=t.child_ref->>'property_ref'
LEFT JOIN cw.properties pp ON pp.entity_id=pe.id AND pp.property_key_id=pk.id
LEFT JOIN cw.properties cp ON cp.entity_id=ce.id AND cp.property_key_id=ck.id;
COMMIT;

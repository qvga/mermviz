///|
fn requirement(source : String) -> String {
  summary(@uml.parse_requirement, source)
}

///|
test "a requirement box lists its type, name and fields" {
  let source =
    #|requirementDiagram
    #|  requirement test_req {
    #|    id: 1
    #|    text: the test text.
    #|    risk: high
    #|    verifymethod: test
    #|  }
    #|  element test_entity {
    #|    type: simulation
    #|    docref: reqs/test_entity
    #|  }
    #|  test_entity - satisfies -> test_req
  inspect(
    requirement(source),
    content=(
      #|requirement TopDown ""
      #|node test_req Rect "<<Requirement>>\ntest_req\n---\nid: 1\ntext: the test text.\nrisk: high\nverifymethod: test" in -1
      #|node test_entity Rounded "<<Element>>\ntest_entity\n---\ntype: simulation\ndocref: reqs/test_entity" in -1 tone 1
      #|edge test_entity -> test_req Solid NoEnd/Arrow "satisfies"
    ),
  )
}

///|
test "each block keyword gives its type line" {
  let source =
    #|requirementDiagram
    #|  requirement a {
    #|  }
    #|  functionalRequirement b {
    #|  }
    #|  performanceRequirement c {
    #|  }
    #|  interfaceRequirement d {
    #|  }
    #|  physicalRequirement e {
    #|  }
    #|  designConstraint f {
    #|  }
    #|  element g {
    #|  }
  inspect(
    requirement(source),
    content=(
      #|requirement TopDown ""
      #|node a Rect "<<Requirement>>\na" in -1
      #|node b Rect "<<Functional Requirement>>\nb" in -1
      #|node c Rect "<<Performance Requirement>>\nc" in -1
      #|node d Rect "<<Interface Requirement>>\nd" in -1
      #|node e Rect "<<Physical Requirement>>\ne" in -1
      #|node f Rect "<<Design Constraint>>\nf" in -1
      #|node g Rounded "<<Element>>\ng" in -1 tone 1
    ),
  )
}

///|
test "a relation points from source to destination in both spellings" {
  let source =
    #|requirementDiagram
    #|  requirement "quoted name" {
    #|    id: "1.1"
    #|    text: "A long quoted text that does not fit in one line of the box."
    #|  }
    #|  element e:::styled {
    #|  }
    #|  e - satisfies -> "quoted name"
    #|  "quoted name" <- copies - other
    #|  direction LR
    #|  classDef styled fill:#f00
    #|  style e fill:#0f0
  inspect(
    requirement(source),
    content=(
      #|requirement LeftRight ""
      #|node quoted name Rect "<<Requirement>>\nquoted name\n---\nid: 1.1\ntext: A long quoted text that does not fit in\none line of the box." in -1
      #|node e Rounded "<<Element>>\ne" in -1 tone 1
      #|node other Rect "other" in -1
      #|edge e -> quoted name Solid NoEnd/Arrow "satisfies"
      #|edge other -> quoted name Solid NoEnd/Arrow "copies"
    ),
  )
}

///|
test "invalid requirement input reports the line and the reason" {
  inspect(
    requirement("requirementDiagram\n  a satisfies b"),
    content=(
      #|error: Line 2: Expected a block such as `requirement name {` or a relation such as `a - satisfies -> b` but found `a satisfies b`.
    ),
  )
  inspect(
    requirement("requirementDiagram\n  wish a {\n  }"),
    content=(
      #|error: Line 2: Unknown block type `wish`. Use `requirement`, `functionalRequirement`, `performanceRequirement`, `interfaceRequirement`, `physicalRequirement`, `designConstraint` or `element`.
    ),
  )
  inspect(
    requirement("requirementDiagram\n  requirement a {\n  no field\n  }"),
    content=(
      #|error: Line 3: Expected a field such as `id: 1` or `}` but found `no field`.
    ),
  )
  inspect(
    requirement("requirementDiagram\n  requirement a {\n  id: 1"),
    content=(
      #|error: Line 3: Missing `}` to close `a`.
    ),
  )
  inspect(
    requirement("requirementDiagram\n  requirement {\n  }"),
    content=(
      #|error: Line 2: Expected a name after `requirement`.
    ),
  )
}

///|
test "the requirement sample parses and lays out" {
  let source =
    #|requirementDiagram
    #|    requirement account_security {
    #|        id: 1
    #|        text: Only the account owner can sign in.
    #|        risk: high
    #|        verifymethod: test
    #|    }
    #|    functionalRequirement two_factor {
    #|        id: 1.1
    #|        text: Sign-in asks for a second factor.
    #|        risk: medium
    #|        verifymethod: demonstration
    #|    }
    #|    performanceRequirement fast_sign_in {
    #|        id: 1.2
    #|        text: Sign-in takes less than two seconds.
    #|    }
    #|    designConstraint no_sms {
    #|        id: 1.3
    #|        text: Codes are not sent by SMS.
    #|        risk: medium
    #|    }
    #|    element auth_service {
    #|        type: service
    #|        docref: docs/auth.md
    #|    }
    #|    account_security - contains -> two_factor
    #|    account_security - contains -> fast_sign_in
    #|    two_factor - refines -> no_sms
    #|    two_factor <- satisfies - auth_service
  inspect(
    requirement(source),
    content=(
      #|requirement TopDown ""
      #|node account_security Rect "<<Requirement>>\naccount_security\n---\nid: 1\ntext: Only the account owner can sign in.\nrisk: high\nverifymethod: test" in -1
      #|node two_factor Rect "<<Functional Requirement>>\ntwo_factor\n---\nid: 1.1\ntext: Sign-in asks for a second factor.\nrisk: medium\nverifymethod: demonstration" in -1
      #|node fast_sign_in Rect "<<Performance Requirement>>\nfast_sign_in\n---\nid: 1.2\ntext: Sign-in takes less than two seconds." in -1
      #|node no_sms Rect "<<Design Constraint>>\nno_sms\n---\nid: 1.3\ntext: Codes are not sent by SMS.\nrisk: medium" in -1
      #|node auth_service Rounded "<<Element>>\nauth_service\n---\ntype: service\ndocref: docs/auth.md" in -1 tone 1
      #|edge account_security -> two_factor Solid NoEnd/Arrow "contains"
      #|edge account_security -> fast_sign_in Solid NoEnd/Arrow "contains"
      #|edge two_factor -> no_sms Solid NoEnd/Arrow "refines"
      #|edge auth_service -> two_factor Solid NoEnd/Arrow "satisfies"
    ),
  )
  inspect(
    layout_summary(@uml.parse_requirement, source),
    content=(
      #|801 x 732, 5 nodes, 0 frames
    ),
  )
}

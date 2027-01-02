{ mlib, lib, flake-parts-lib, ... }:
let
  inherit (lib) flip;
  inherit (mlib) swap turn;
  # inherit (mlib.constraints) satisfiesAny;

  #? removeAttrByPath :: Set -> [ String ] -> Set;
  removeAttrByPath =
    set: path:
    removeAttrsByPath set (lib.init path) [(lib.last path)]
    ;

  lists.append = mlib.turn (lib.flip lib.concat) lib.singleton;
  lists.prepend = mlib.turn lib.concat lib.singleton;

  #? removeAttrByPath :: Set -> [ String ] -> Set;
  removeAttrsByPath =
    let
      build-op =
        acc: name:
        {
          inherit name;
          value = builtins.getAttr name acc.value;
          prev = acc;
        }
        ;

      merge-op =
        root:
        { prev, name, value }:
        if    prev == root
        then  prev // { ${name} = value; }
        else
          merge-op
            root
            (prev // { value = prev.value // { ${name} = value; }; })
        ;
    in
      set: path: attrs:
      let
        len = builtins.length path;
        head = builtins.head path;

        cases =
          {
            "0" = set;
            "1" = removeAttrs set path;
            "2" =
              set
            //
              { ${head} = removeAttrs set.${head} (builtins.tail path); }
              ;
          }
          ;

        fallback =
          let
            last =
              builtins.foldl'
                build-op
                { name = head; prev = set; value = set.${head}; }
                (builtins.tail path)
              ;
          in
            merge-op set (last // { value = removeAttrs last.value attrs; })
          ;
      in
        cases.${toString len} or fallback
    ;

  # isOrFunctionTo = type: lib.types.either type (lib.types.functionTo type);
  isOrFunctionTo =
    let
      inherit (mlib.lists) tuple;

      pipe' = lib.flip mlib.trivial.pipe;

      mapDefs =
        (flip mlib.trivial.updateAttrsWith)
          (
            pipe'
              [
                (builtins.getAttr "value")
                lib.toFunction
                (lib.nameValuePair "value")
                lib.singleton
                builtins.listToAttrs
              ]
          )
        ;

      name = "isOrFunctionTo";
      getDescription = builtins.getAttr "description";

      typeRecipe-base =
        {
          check =
            pipe'
              [
                (builtins.getAttr "check")
                (tuple lib.isFunction)
                mlib.constraints.satisfiesAny
              ]
            ;

          description =
            pipe'
              [
                getDescription
                (mlib.fanout lists.prepend (tuple "or a function returning"))
                (builtins.concatStringsSep " ")
              ]
            ;

          merge =
            mlib.turn
              (mlib.turn (lib.flip mlib.turn (map mapDefs)))
              (builtins.getAttr "merge")
            ;
        }
        ;
    in
      mlib.turn
        lib.types.mkOptionType
        (
          mlib.turn
            (lib.mergeAttrs { inherit name; })
            (
              mlib.turn
                ((lib.flip builtins.mapAttrs) typeRecipe-base)
                (mlib.turn lib.const mlib.swap)
            )
        )
    ;

  removeModuleOptionsByPath =
    modulepath: options:
    let
      f = lib.toFunction (import modulepath);
    in
      {
        __functionArgs = lib.functionArgs f;
        __functor =
          { __functionArgs, ... }:
          args:
          builtins.foldl'
            removeAttrByPath
            (f (builtins.intersectAttrs __functionArgs args))
            options
        //
          { _file = modulepath; }
          ;
      }
    ;

  mkPerSystemModule =
    value:
    { options.perSystem = flake-parts-lib.mkPerSystemOption value; }
    ;
in
  {
    inherit
      isOrFunctionTo
      removeAttrByPath
      removeAttrsByPath
      removeModuleOptionsByPath
      mkPerSystemModule
      swap
      turn
      ;
  }
